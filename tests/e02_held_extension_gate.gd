extends SceneTree
const BASE := "res://examples/breakwater_r74/BreakwaterR74E02WstJoinTrialQA.tscn"
const TRIAL := "res://examples/breakwater_r74/e02_held_extension/E02HeldExtensionQA.tscn"
var check_count := 0
var errors: Array = []

func _initialize() -> void:
	run.call_deferred()

func check(ok:bool,key:Variant) -> void:
	check_count+=1
	if not ok: errors.append(key)

func ray(from:Vector3,to:Vector3,exclude:Array[RID]=[]) -> Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,1,exclude))

func footprint_unchanged() -> Array:
	var rows: Array = []
	for i in 7:
		for j in 10:
			var pos:=Vector3(28.1+.96*i,0.,47.1+.86*j)
			var h:=ray(pos+Vector3.UP*5.,pos-Vector3.UP*4.)
			rows.append([] if h.is_empty() else [str(h.collider.name),h.position.y])
	return rows

func fingerprints(scene:Node) -> Dictionary:
	var rows: Dictionary = {}
	for b:StaticBody3D in scene.find_children("*","StaticBody3D",true,false):
		if b.name=="MacroFormationCollision": continue
		for c:CollisionShape3D in b.find_children("*","CollisionShape3D",true,false):
			var shape: Variant=c.shape.get_faces() if c.shape is ConcavePolygonShape3D else c.shape.size if c.shape is BoxShape3D else null
			var hash:=HashingContext.new()
			hash.start(HashingContext.HASH_SHA256)
			hash.update(var_to_bytes(shape))
			rows[str(scene.get_path_to(b))+"#"+str(c.get_index())]=[c.global_transform,b.collision_layer,hash.finish().hex_encode()]
	return rows

func hard_faces(terrain: Node) -> Dictionary:
	var output := {}
	for region: String in terrain.P75_REGIONS:
		if region == "TieInCaps":
			continue
		var raw: Dictionary = terrain._e02_parts[0][region]
		var vertices := PackedVector3Array()
		for i in range(0, raw.faces.size(), 3):
			if maxf(raw.coords[i].x, maxf(raw.coords[i+1].x, raw.coords[i+2].x)) <= 145.:
				vertices.append_array([raw.faces[i], raw.faces[i+1], raw.faces[i+2]])
		if not vertices.is_empty():
			output[region] = vertices
	return output

func run() -> void:
	var baseline:Node3D=load(BASE).instantiate()
	root.add_child(baseline)
	for i in 8: await physics_frame
	var baseline_terrain: Node = baseline.get_node("R74Terrain")
	if not baseline_terrain.e02_installed:
		print("E02_EXTENSION_NATIVE ",JSON.stringify({"failures":1,"first":["baseline E02 was not mounted"]}))
		quit(1)
		return
	var old:=fingerprints(baseline)
	var before:=footprint_unchanged()
	var old_hard := hard_faces(baseline_terrain)
	baseline.free()
	var scene:Node3D=load(TRIAL).instantiate()
	root.add_child(scene)
	for i in 8: await physics_frame
	var terrain:Node=scene.get_node("R74Terrain")
	var caps:Node=scene.get_node("E02OuterHolds")
	check(terrain.e02_installed,"native road emitted")
	check(caps.closed_ready and caps.installed.size()==2,"exactly two outer caps")
	if not errors.is_empty():
		print("E02_EXTENSION_NATIVE ",JSON.stringify({"checks":check_count,"failures":errors.size(),"first":errors}))
		quit(1)
		return
	check(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one macro floor owner")
	var current:=fingerprints(scene)
	var count_vertices := 0
	var retained := 0
	var new_hard := hard_faces(terrain)
	for region: String in old_hard:
		check(new_hard.get(region) == old_hard[region], ["exact old hard triangle vertices", region])
		count_vertices += old_hard[region].size()
	for key:String in old:
		if key.contains("E02WstJoin") or key.contains("E02Section01EndHold"): continue
		retained+=1
		var a:Array=old[key]
		var b:Array=current.get(key,[])
		check(b.size()==3 and a[0].is_equal_approx(b[0]) and a[1]==b[1] and a[2]==b[2],["retained body",key])
	var after:=footprint_unchanged()
	var old_drift:=0.
	for i in before.size():
		var a:Array=before[i]
		var b:Array=after[i]
		var d:=absf(a[1]-b[1]) if a.size()==2 and b.size()==2 else INF
		check(is_finite(d) and a[0]==b[0] and d<=.0001,["WST15 unchanged",i,a,b])
		old_drift=maxf(old_drift,d)
	var dx:=0.
	var floors:=0
	var expected_name:="E02WstJoin"
	for i in range(973):
		var s:=50.76+.1*i
		for u:float in [-6.21,-5.88,-5.25,-4.1,-3.6,-1.6,-.18,0.,.18,1.6,3.6,4.1,5.25,5.88,6.21]:
			var p:Vector2=terrain._e02_xz(s,u)
			var y:float=terrain.e02_surface_y(s,u)
			var a:=Vector3(p.x,y+.030,p.y)
			var h:=ray(a,Vector3(p.x,y-.07,p.y))
			var owner:=str(h.collider.get_parent().name) if not h.is_empty() else ""
			check(owner.begins_with(expected_name),["one planned owner",s,u,owner])
			if h.is_empty(): continue
			var dz:=absf(h.position.y-y)
			dx=maxf(dx,dz)
			check(dz<=.0045,["native floor height",s,u,dz])
			check(ray(a,Vector3(p.x,-4,p.y),[h.rid]).is_empty(),["unwanted extra floor",s,u])
			floors+=1
	for a:float in [52.16,78.84,79.,96.,96.16,144.84,146.59]:
		var n:Vector2=terrain.e02_right_at(a)
		var f:=Vector3(-n.y,0,n.x)
		for u:float in [-6.12,-3.2,0.,3.2,6.12]:
			var xy:Vector2=terrain._e02_xz(a,u)
			var mid:=Vector3(xy.x,terrain.e02_surface_y(a,u)+.46,xy.y)
			for d:float in [-1.,1.]:
				var h:=ray(mid+.7*f*d,mid-.7*f*d)
				if a==52.16 or a==146.59:
					check(not h.is_empty() and h.collider.is_in_group("e02_terminal_guard"),["outer cap",a,u,d])
				else:
					check(h.is_empty(),["former interior wall remains",a,u,d])
	var sweeps := 0
	var capsule := CapsuleShape3D.new()
	capsule.height = .30
	capsule.radius = .12
	for spec: Dictionary in caps.installed.values():
		var n: Vector2 = spec.axis
		var forward := Vector3(-n.y,0.,n.x)
		for rel: float in [-.44,-.25,0.,.25,.44]:
			var xy: Vector2 = spec.xz + spec.axis*float(spec.width)*rel
			var mid := Vector3(xy.x,spec.bottom+.72,xy.y)
			for side: float in [-1.,1.]:
				var delta := forward*.75*side
				var h := ray(mid+delta,mid-delta)
				check(not h.is_empty() and h.collider==spec.body,["exact stop",spec.id,rel,side])
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = capsule
				q.transform = Transform3D(Basis.IDENTITY,mid+delta)
				q.motion = -delta*2.
				q.collision_mask = 1
				var result := root.world_3d.direct_space_state.cast_motion(q)
				check(result.size()==2 and result[0]>.0 and result[1]<1.,["swept stop",spec.id,rel,side])
				sweeps += 1
	var destination:=OS.get_environment("E02_EXTENSION_FOOTPRINT")
	if not destination.is_empty():
		var surface:Dictionary={"formation":[],"asphalt":[],"caps":[]}
		for region:String in terrain.P75_REGIONS:
			var collider:CollisionShape3D=terrain.get_node(expected_name+region+"/Collision").get_child(0)
			var verts:PackedVector3Array=collider.shape.get_faces()
			for j in range(0,verts.size(),3):
				var row: Array=[]
				for k in 3:
					var v:=collider.to_global(verts[j+k])
					row.append([v.x,v.z])
				surface.formation.append(row)
				if region=="Carriageway": surface.asphalt.append(row)
		for spec:Dictionary in caps.installed.values():
			var row:Array=[]
			for v:Vector2 in spec.footprint: row.append([v.x,v.y])
			surface.caps.append(row)
		var out:=FileAccess.open(destination,FileAccess.WRITE)
		check(out!=null,"opened footprint export")
		if out!=null: out.store_string(JSON.stringify(surface))
	print("E02_EXTENSION_NATIVE ",JSON.stringify({"checks":check_count,"failures":errors.size(),"first":errors.slice(0,12),"floor_rays":floors,"max_floor_delta_mm":dx*1000.,"wst15_drift_mm":old_drift*1000.,"retained_shapes":retained,"retained_old_hard_vertices":count_vertices,"new_hard_m":1.75,"added_s_m":[145.,146.75],"stop_capsule_sweeps":sweeps}))
	quit(int(not errors.is_empty()))
