extends SceneTree
## Entry test, not a ride authorization or geometric replacement for area gates.
const WORK := "res://examples/breakwater_r74/review/BreakwaterWholeDistrictReview.tscn"
const WHOLE := "res://examples/breakwater_r74/BreakwaterR74WholeDistrictQA.tscn"
const LAB := "res://main.tscn"
const DOCK := "res://examples/map_assets/breakwater_practice.tscn"
const CLOSED_FEATURES := ["H03Bowl","H03ClosedPerimeter","BendClosure","BowlClosure",
	"R74Terrain","MacroFormationCollision","R71Architecture","Held W6",
	"LU02DispatchDressing","LU02FreightPadPaving","LockedServiceGate",
	"Y04ScaffoldStaging","Y04WorkMarkings"]
var checks := 0
var errors: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, why: String) -> void:
	checks+=1
	if not ok:
		errors.append(why)

func named(node: Node, id: String) -> Array[Node]:
	return node.find_children(id,"",true,false)

func settle() -> void:
	for _step in 4:
		await process_frame

func kept_private(node: Node) -> bool:
	for label: String in CLOSED_FEATURES+["DistrictInspectionMarkers"]:
		if not named(node,label).is_empty():
			return false
	return true

func press(scene: Node, label: String) -> bool:
	for child in scene.find_children("*","Button",true,false):
		if child.text==label:
			child.pressed.emit()
			return true
	return false

func run() -> void:
	var src := load(WORK) as PackedScene
	if src==null:
		quit(2)
		return
	var vp := SubViewport.new()
	vp.world_3d=World3D.new()
	vp.size=Vector2i(1280,720)
	root.add_child(vp)
	var viewer := src.instantiate()
	vp.add_child(viewer)
	await settle()
	var district: Node3D=viewer.produced_district
	check(district.scene_file_path==WHOLE,"viewer points to wrong scene")
	check(String(district.get_meta("status","")).contains("CLOSED"),"combined scene not explicitly closed")
	for name: String in CLOSED_FEATURES:
		check(named(district,name).size()==1,"missing or duplicate "+name)
	var inspected_boards := named(district,"DistrictInspectionMarkers")
	if not inspected_boards.is_empty():
		check(inspected_boards.size()==1 and inspected_boards[0].get("installed")==true,"incomplete or duplicate inspection markers")
		for name: String in ["H03EastRegistration","LU02NorthRegister","Y04SouthRegister"]:
			check(named(inspected_boards[0],name).size()==1,"missing or duplicate inspection ID "+name)
	check(district.find_children("*","WorldEnvironment",true,false).size()==1,"duplicate world environment")
	check(district.find_children("*","CharacterBody3D",true,false).is_empty(),"unexpected rider")
	check(district.find_children("*","RigidBody3D",true,false).is_empty(),"unexpected dynamic cargo")
	check(viewer.find_children("*","CollisionObject3D",true,false).size()==district.find_children("*","CollisionObject3D",true,false).size(),"viewer added collision")
	check(viewer.get_children().filter(func(a):return a is Camera3D).size()==1,"viewer added multiple cameras")
	check(vp.get_camera_3d()==viewer.camera,"wrong current camera")
	check(viewer.controls.size()==9,"expected prior and freight review stations")
	for index: int in range(viewer.controls.size()):
		viewer.controls[index].pressed.emit()
		var stop: Dictionary=viewer.stations[index]
		var p: Vector3=stop.target
		check(viewer.selected==index and viewer.controls[index].button_pressed and viewer.panel_title.text==stop.title,"station did not switch: "+stop.name)
		check(not viewer.camera.is_position_behind(p) and vp.get_visible_rect().grow(-20).has_point(viewer.camera.unproject_position(p)),"station target outside frame: "+stop.name)
	var k := InputEventKey.new()
	k.keycode=KEY_E
	k.pressed=true
	viewer._unhandled_key_input(k)
	check(viewer.selected==0,"E fails to wrap from W6 to District")
	k.keycode=KEY_Q
	viewer._unhandled_key_input(k)
	check(viewer.selected==8,"Q fails to wrap from District to W6")
	await physics_frame
	var h03d_empty := 0
	var direct := district.get_world_3d().direct_space_state
	for x: float in [-476.,-470.,-464.,-457.,-452.]:
		for z: float in [155.,168.,189.,213.,230.]:
			var r := direct.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,18,z),Vector3(x,-16,z)))
			check(r.is_empty(),"H03D reserve gained terrain: %.1f, %.1f" % [x,z])
			if r.is_empty():
				h03d_empty+=1
	var stats := {
		"mesh_nodes":district.find_children("*","MeshInstance3D",true,false).size(),
		"static_bodies":district.find_children("*","StaticBody3D",true,false).size(),
		"h03d_void_columns":h03d_empty,
		"review_stations":viewer.controls.size(),
	}
	vp.queue_free()
	await settle()
	check(ProjectSettings.get_setting("application/run/main_scene")==LAB,"main scene changed")
	check(change_scene_to_file(LAB)==OK,"Ramp Lab failed to load")
	await settle()
	check(kept_private(current_scene),"closed features loaded in Ramp Lab")
	check(press(current_scene,"Dock practice"),"missing Dock practice button")
	await settle()
	check(current_scene.scene_file_path==DOCK and kept_private(current_scene),"live dock redirect or loaded private content")
	check(press(current_scene,"Ramp lab"),"missing Ramp lab return button")
	await settle()
	check(current_scene.scene_file_path==LAB and kept_private(current_scene),"Ramp lab roundtrip failed")
	print(JSON.stringify({"checks":checks,"errors":errors,"observed":stats,"last_live_scene":current_scene.scene_file_path}))
	quit(0 if errors.is_empty() else 1)
