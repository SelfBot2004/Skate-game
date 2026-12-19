extends SceneTree
const MAP := preload("res://examples/breakwater_r74/BreakwaterR74WholeDistrictQA.tscn")
const LANE := preload("res://examples/breakwater_r74/quayside/BasinCargoAndEastWharf.tscn")
const PLAN := "res://docs/breakwater-docks/R7.1/Breakwater_Docks_Masterplan_R7_1.json"
var checks := 0
var errors:Array[String]=[]
func _initialize()->void:
	run.call_deferred()
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:errors.append(label)
func aabb(n:Node3D)->AABB:
	var global:=AABB()
	var first:=true
	for mi:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
		var box:=mi.global_transform*mi.get_aabb()
		global=box if first else global.merge(box)
		first=false
	return global
func ray(space:PhysicsDirectSpaceState3D,p:Vector2,skip:Array[RID]=[])->Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,35,p.y),Vector3(p.x,-8,p.y),1,skip))
func bounds(a:AABB)->Array:
	return [[a.position.x,a.position.y,a.position.z],[a.end.x,a.end.y,a.end.z]]
func run()->void:
	var m:=MAP.instantiate() as Node3D
	root.add_child(m)
	for i in 8:await physics_frame
	var world:=m.get_world_3d().direct_space_state
	var originals:=m.find_children("*","StaticBody3D",true,false)
	var guard_probes:Array[Vector2]=[]
	for z:float in [179.,181.,208.,211.,214.,238.,240.,242.,271.,276.]:
		for x:float in [-48.,-45.5,-42.5,-40.5,-26.,-15.]:
			guard_probes.append(Vector2(x,z))
	var old:Array=[]
	for point in guard_probes:
		var h:=ray(world,point)
		old.append([null,0.] if h.is_empty() else [h.collider,h.position.y])
	var a:=LANE.instantiate() as Node3D
	m.add_child(a)
	for i in 8:await physics_frame
	var plan:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	var hull:Node3D=a.get_node("H04CoastalCargoFreighter")
	var hull_box:=aabb(hull)
	var footprint:Array=[]
	for row:Dictionary in plan.items:
		if row.id=="H04":footprint=row.bounds
	ck(footprint.size()==4 and hull_box.position.x>float(footprint[0]) and hull_box.end.x<float(footprint[2])
		and hull_box.position.z>float(footprint[1]) and hull_box.end.z<float(footprint[3]), "actual H04 silhouette inside surveyed working berth")
	ck(hull_box.position.y<-2.50 and hull_box.end.y>8.0,"hull immersed in actual preview water datum")
	ck(hull.find_children("*","CollisionObject3D",true,false).is_empty(),"ship visual only")
	for i in guard_probes.size():
		var h:=ray(world,guard_probes[i])
		ck((h.is_empty() and old[i][0]==null) or (not h.is_empty() and h.collider==old[i][0] and absf(h.position.y-old[i][1])<.00001),
			"gangway approach and water unchanged "+str(guard_probes[i]))
	var rail_boxes:Array=[]
	var widths:Array=[]
	var foot_delta:=0.
	for i in range(1,5):
		var rail:Node3D=a.get_node("BerthRailStrip%02d"%i)
		var box:=aabb(rail)
		ck(rail.find_children("*","CollisionObject3D",true,false).is_empty(),"no phantom rail collider")
		for ii in 5:
			for dx:float in [-.46,0.,.46]:
				var p:=Vector2(rail.position.x+dx,rail.position.z-4.+2.*ii)
				var h:=ray(world,p)
				ck(not h.is_empty() and h.collider.name=="MacroFormationCollision","native rail substrate "+str(p))
				if not h.is_empty():
					foot_delta=maxf(foot_delta,absf(box.position.y-h.position.y))
		if i>1:ck(absf(box.position.z-widths[-1])<.001,"end-to-end rail module seam")
		widths.append(box.end.z)
		rail_boxes.append(bounds(box))
	var blocks:=a.find_children("*","StaticBody3D",true,false)
	var occupied:Array=[]
	for b:StaticBody3D in blocks:
		var s:=b.get_child(0) as CollisionShape3D
		var box:=s.shape as BoxShape3D
		var d:=box.size*.5
		var ring:Array=[]
		for q:Vector3 in [Vector3(-d.x,-d.y,-d.z),Vector3(d.x,-d.y,-d.z),Vector3(d.x,-d.y,d.z),Vector3(-d.x,-d.y,d.z)]:
			var p:=s.to_global(q)
			var h:=ray(world,Vector2(p.x,p.z),[b.get_rid()])
			ring.append([p.x,p.z])
			ck(not h.is_empty() and h.collider.name=="MacroFormationCollision" and absf(h.position.y-p.y)<.07,
				"landed equipment corner "+str(a.get_path_to(b))+str(p))
		var hit:=ray(world,Vector2(s.global_position.x,s.global_position.z))
		ck(not hit.is_empty() and hit.collider==b,"actual solid equipment")
		occupied.append({"name":str(a.get_path_to(b)),"ring":ring})
	var mesh_count:=0
	var triangles:=0
	for n:Node3D in a.get_children():
		if not n.scene_file_path.ends_with(".glb"):continue
		mesh_count+=1
		for mi:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
			triangles+=mi.mesh.get_faces().size()/3
	for b in originals:ck(is_instance_valid(b),"no previous bodies changed")
	ck(m.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"single original macro terrain")
	ck(mesh_count==10 and blocks.size()==3,"expected actual prefab and solid counts")
	print("EAST_WHARF_GATE ",JSON.stringify({"checks":checks,"errors":errors,"premade_instances":mesh_count,
		"existing_bodies":originals.size(),"solid_equipment":blocks.size(),"premade_triangles":triangles,"unchanged_gangway_rays":guard_probes.size(),
		"vessel_bounds":bounds(hull_box),"rails":rail_boxes,"max_rail_to_ground_delta_mm":foot_delta*1000.,
		"solid_footprints":occupied}))
	quit(int(not errors.is_empty()))
