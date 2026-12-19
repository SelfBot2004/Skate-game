extends SceneTree
## Mountable dressing only. Baseline/candidate share the exact same map instance.
const DISTRICT := preload("res://examples/breakwater_r74/BreakwaterR74WholeDistrictQA.tscn")
const ADDITION := preload("res://examples/breakwater_r74/quayside/SouthBasinQuayDressing.tscn")
const EXPECT := ["ShipToShoreCrane","TugAtStandbyBerth","MarineStoresISO","LiftOnStandby","QuayLashingRack",
	"QuayTwistlockBin","FluidPalletUnderBoom","FluidPalletAtStores","MooringModule1","MooringModule2",
	"MooringModule3","MooringModule4","RecessedWaterRescueLadder"]
var checks := 0
var errors:Array[String]=[]
func _initialize() -> void:
	run.call_deferred()
func ck(ok:bool, what:String) -> void:
	checks+=1
	if not ok:errors.append(what)
func base_floor(space:PhysicsDirectSpaceState3D, q:Vector2) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(
		Vector3(q.x,40,q.y),Vector3(q.x,-8,q.y),1))

func run() -> void:
	var m:=DISTRICT.instantiate() as Node3D
	root.add_child(m)
	for i in 8:await physics_frame
	var space:=m.get_world_3d().direct_space_state
	var previous:=m.find_children("*","StaticBody3D",true,false)
	var walk:Array[Vector2]=[]
	var ground:Array[float]=[]
	for i in 47:
		for z:float in [291.,291.4,291.8,292.2]:
			var xy:=Vector2(67.+i*.5,z)
			var h:=base_floor(space,xy)
			ck(not h.is_empty() and h.collider.name=="MacroFormationCollision","original walk floor %s"%str(xy))
			walk.append(xy)
			ground.append(float(h.get("position",Vector3.ZERO).y))
	var a:=ADDITION.instantiate() as Node3D
	m.add_child(a)
	for i in 8:await physics_frame
	for i in walk.size():
		var h:=base_floor(space,walk[i])
		ck(not h.is_empty() and h.collider.name=="MacroFormationCollision" and absf(h.position.y-ground[i])<.00001,
			"footway remains untouched %s"%str(walk[i]))
	for n in previous: ck(is_instance_valid(n),"unaltered existing body")
	var triangles:=0
	for id:String in EXPECT:
		var n:Node=a.get_node_or_null(id)
		ck(n!=null and n.scene_file_path.ends_with(".glb"),"actual premade mesh "+id)
		if n==null:continue
		for mi:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
			for x in mi.mesh.get_faces():triangles+=1
	var solids:=a.find_children("*","StaticBody3D",true,false)
	var poly:Array=[]
	var solid_max_under:=0.
	for b:StaticBody3D in solids:
		var shell:=b.find_child("*",false,false) as CollisionShape3D
		ck(shell!=null and shell.shape is BoxShape3D,"appropriate static solid only "+str(b.name))
		if shell==null or not shell.shape is BoxShape3D:continue
		var shape:=shell.shape as BoxShape3D
		var hx:=shape.size.x*.5
		var hz:=shape.size.z*.5
		var hy:=shape.size.y*.5
		var ring:Array=[]
		for o:Vector3 in [Vector3(-hx,0,-hz),Vector3(hx,0,-hz),Vector3(hx,0,hz),Vector3(-hx,0,hz)]:
			var world:=shell.to_global(o)
			ring.append([world.x,world.z])
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(world.x,40,world.z),
				Vector3(world.x,-8,world.z),1, [b.get_rid()]))
			ck(not hit.is_empty(),"ground under solid "+str(a.get_path_to(b))+str(world))
		var q:=shell.global_position
		var excluded:Array[RID]=[]
		for s:StaticBody3D in solids:excluded.append(s.get_rid())
		var base:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x,30,q.z),
				Vector3(q.x,-8,q.z),1,excluded))
		if not base.is_empty() and not String(b.name).begins_with("CraneFoot"):
			solid_max_under=maxf(solid_max_under,q.y-hy-base.position.y)
			ck(absf(q.y-hy-base.position.y)<.075,"level-ground anchor "+str(b.name))
		poly.append({"name":str(a.get_path_to(b)),"ring":ring})
		# From immediately over the solid with an exact expected top hit.
		if not String(b.name).begins_with("CraneRailSeat"):
			var shot:=space.intersect_ray(PhysicsRayQueryParameters3D.create(q+Vector3.UP*(hy+.065),
					q+Vector3.UP*(hy-.07),1))
			ck(not shot.is_empty() and shot.collider==b,"native-solid ray "+str(a.get_path_to(b)))
	var tug:=a.get_node("TugAtStandbyBerth")
	ck(tug.find_children("*","CollisionObject3D",true,false).is_empty(),"no water walking/boarding collider")
	ck(a.get_node("RecessedWaterRescueLadder").find_children("*","CollisionObject3D",true,false).is_empty(),"no ladder shortcut")
	ck(m.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"exactly one original terrain")
	var survey={"checks":checks,"errors":errors,"premade_instances":EXPECT.size(),"solids":solids.size(),
		"original_static_bodies":previous.size(),"footway_samples_each":walk.size(),
		"triangles":triangles/3,"max_solid_bottom_above_existing_surface_mm":solid_max_under*1000.,
		"solid_footprints":poly}
	print("SOUTH_QUAY_GATE ",JSON.stringify(survey))
	quit(int(not errors.is_empty()))
