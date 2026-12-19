extends SceneTree
## Narrow check on the bound candidate and its real, unchanged closed guard.
const SIGN := preload("res://examples/breakwater_r74/p75_signage/P75StaffCourtID.tscn")
var errors: Array[String]=[]
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok:bool,msg:String) -> void:
	checks+=1
	if not ok: errors.append(msg)

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Supply canonical scene path to review gate")
		quit(2); return
	var scene:=load(args[0]) as PackedScene
	if scene==null: quit(2); return
	var world:=SubViewport.new()
	world.world_3d=World3D.new()
	root.add_child(world)
	var site:=scene.instantiate() as Node3D
	world.add_child(site)
	for tick in 6: await physics_frame
	var existing := site.get_node_or_null("P75StaffCourtID")
	check(existing!=null,"P75 inspection plate missing in canonical assembly")
	if existing!=null:
		existing.free()
	var guard:=site.get_node_or_null("R74Terrain/P75DriveHold") as StaticBody3D
	check(guard!=null,"P75 actual driveway hold missing")
	if guard==null:
		print(JSON.stringify({"checks":checks,"errors":errors})); quit(1); return
	var old:Array=[]
	var probes:Array=[]
	for i in range(-6,7):
		for y in [.30,.49,.61,.78]:
			var start:=guard.to_global(Vector3(i*.39,y,1.))
			var end:=guard.to_global(Vector3(i*.39,y,-1.))
			probes.append([start,end])
			old.append(hit(world.world_3d,start,end))
	var item:=SIGN.instantiate() as Node3D
	site.add_child(item)
	for tick in 4: await physics_frame
	check(item.get("installed")==true,"guard-constrained sign failed to fit")
	check(item.find_children("*","CollisionObject3D",true,false).is_empty(),"added collision")
	check(item.find_children("*","MeshInstance3D",true,false).size()==7,"wrong fittings count")
	check(item.find_children("*","Label3D",true,false).size()==2,"wrong plate wording count")
	var plate:=item.get_node_or_null("StaffCourtInspectionPlate") as Node3D
	if plate!=null:
		check(plate.global_basis.z.dot(Vector3.BACK)>.95,"ID not facing exterior of court")
		check((plate.get_node("BoundaryStatus") as Label3D).text=="ACCESS HELD","sign may imply access")
	for i in probes.size():
		check(old[i]==hit(world.world_3d,probes[i][0],probes[i][1]),"driveway hold ray changed "+str(i))
	var valid := 0
	for row:Dictionary in old:
		if row.get("collider")==guard: valid+=1
	check(valid>=13,"insufficient probes hit real guard")
	print(JSON.stringify({"checks":checks,"errors":errors,"unchanged_rays":probes.size(),"guard_hits":valid}))
	quit(0 if errors.is_empty() else 1)

func hit(space:World3D,a:Vector3,b:Vector3) -> Dictionary:
	return space.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b))
