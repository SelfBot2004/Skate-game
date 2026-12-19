extends SceneTree

const BASE := preload("res://examples/breakwater_r74/BreakwaterR74WeighbridgeQA.tscn")
const ADDON := preload("res://examples/breakwater_r74/b10_north_details/B10NorthServiceDetails.tscn")
var checks: int = 0
var faults: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok: faults.append(why)

func ray(world: World3D, a:Vector3, b:Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a,b)
	return world.direct_space_state.intersect_ray(q)

func run() -> void:
	var vp := SubViewport.new()
	vp.world_3d=World3D.new()
	root.add_child(vp)
	var site := BASE.instantiate()
	vp.add_child(site)
	for i in 3: await physics_frame
	var before: Array = []
	var tests: Array = []
	for z:float in [149.,150.,151.05]:
		for x:float in [-200.,-199.55,-199.02,-198.8,-198.0]:
			for y:float in [1.06,2.076,2.303,3.145,3.54]:
				tests.append([Vector3(x,y,z),Vector3(x,y,151.7)])
	for pair:Array in tests:
		var h := ray(vp.world_3d,pair[0],pair[1])
		before.append(null if h.is_empty() else [h.position,h.normal,h.rid])
	var art := ADDON.instantiate() as Node3D
	site.add_child(art)
	for i in 6: await physics_frame
	check(art.get("installed")==true,"hardware not installed on actual native wall")
	check(art.get_child_count()==3,"exactly three unique wall fixtures expected")
	check(art.find_children("*","CollisionObject3D",true,false).is_empty(),"decor must not alter collision")
	check(not site.has_node("B10NorthServiceDetails2"),"unexpected duplicate scene")
	var total := 0
	for item:Node3D in art.get_children():
		var m := item.get_node_or_null("NativeFabrication") as MeshInstance3D
		check(m!=null and m.mesh!=null,"missing fabricated native mesh "+item.name)
		if m==null: continue
		var b := m.global_transform*m.get_aabb()
		check(b.position.x>-200.0 and b.end.x<-198.2,"modifier approaches ACC-B10 or western return")
		check(b.position.z>=150.950 and b.end.z>=151.0 and b.end.z<=151.027,"unsafe exterior projection or detached hardware")
		check(b.position.y>1.79 and b.end.y<3.35,"floor, roof or trim overlap")
		check(m.mesh.get_surface_count()<=4,"unexpected native surface count")
		total += m.mesh.get_surface_count()
	for i in tests.size():
		var h := ray(vp.world_3d,tests[i][0],tests[i][1])
		var r = null if h.is_empty() else [h.position,h.normal,h.rid]
		check(r==before[i],"North wall ray changed "+str(tests[i]))
	check(ProjectSettings.get_setting("application/run/main_scene")=="res://main.tscn","live entry changed")
	print(JSON.stringify({"checks":checks,"faults":faults,"comparison_rays":tests.size(),"hardware_surfaces":total}))
	quit(0 if faults.is_empty() else 1)
