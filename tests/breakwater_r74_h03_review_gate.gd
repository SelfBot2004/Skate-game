extends SceneTree
## Does not replace exact geometry, depth or verified ride gates. Tests closed
## viewer, existing guards, the deep protected excavation gap, and menu isolation.
const REVIEW := "res://examples/breakwater_r74/review/BreakwaterH03Review.tscn"
const H03 := "res://examples/breakwater_r74/BreakwaterR74H03BowlQA.tscn"
const LAB := "res://main.tscn"
const DOCK := "res://examples/map_assets/breakwater_practice.tscn"
var checks := 0
var errors: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		errors.append(detail)

func click(scene: Node, label: String) -> bool:
	for b in scene.find_children("*","Button",true,false):
		if b.text == label:
			b.pressed.emit()
			return true
	return false

func blank(scene: Node) -> bool:
	for n in ["H03Bowl","H03BowlCollision","R74Terrain","BendClosure"]:
		if not scene.find_children(n,"",true,false).is_empty():
			return false
	return true

func settle() -> void:
	for _i in 4:
		await process_frame

func run() -> void:
	var scene := load(REVIEW) as PackedScene
	if scene == null:
		quit(2)
		return
	var instance := scene.instantiate()
	var vp := SubViewport.new()
	vp.size = Vector2i(1280,720)
	vp.world_3d = World3D.new()
	root.add_child(vp)
	vp.add_child(instance)
	await settle()
	var dock: Node3D = instance.produced_district
	ck(instance.district.resource_path==H03, "wrong scene reference")
	ck(instance.stations.size()==7, "original and optional stations not preserved")
	var terrain := dock.get_node_or_null("R74Terrain")
	ck(terrain != null and terrain.get("h03_generated")==true, "bowl did not generate")
	ck(dock.find_children("MacroFormationCollision","",true,false).size()==1, "unexpected second macro owner")
	ck(_good_mesh(terrain.get_node_or_null("H03Bowl")), "actual H03Bowl mesh absent")
	ck(dock.find_children("*","CharacterBody3D",true,false).is_empty(), "review started a rider")
	ck(dock.find_children("BowlClosure","StaticBody3D",true,false).size()==1, "prior HA-H03-2 closure missing")
	ck(dock.find_children("BendClosure","",true,false).size()==1, "prior HA-H03-1 bend closure missing")
	var gate := dock.get_node_or_null("H03ClosedPerimeter")
	ck(gate != null and gate.get("installed")==true, "new H03 perimeter missing or incomplete")
	ck(dock.find_children("LockedServiceGate","",true,false).size()==1, "prior workshop gate missing")
	ck(vp.get_camera_3d()==instance.camera, "review camera ownership")
	ck(instance.get_children().filter(func(x):return x is Camera3D).size()==1,"duplicate added review camera")
	ck(instance.find_children("*","CollisionObject3D",true,false).size()==dock.find_children("*","CollisionObject3D",true,false).size(),"review introduced colliders")
	ck(instance.controls[6].text=="H03 Bowl","H03 tab missing")
	instance.controls[6].pressed.emit()
	ck(instance.selected==6 and instance.controls[6].button_pressed,"H03 station selection")
	ck(instance.panel_note.text.contains("closed") or instance.panel_note.text.contains("Closed"),"closed status not readable")
	ck(instance.panel_note.text.contains("H03D remains unbuilt"),"separate H03D hold not readable")
	var screen := vp.get_visible_rect().grow(-20)
	var points: Array[Vector3] = [Vector3(-226,.7,166), Vector3(-162,.7,166), Vector3(-226,.7,222), Vector3(-162,.7,222),Vector3(-196,-5.291,194)]
	var frame := []
	for p in points:
		var q: Vector2 = instance.camera.unproject_position(p)
		frame.append([q.x,q.y])
		ck(not instance.camera.is_position_behind(p) and screen.has_point(q),"H03 excavation anchor out of frame")
	var keyboard := InputEventKey.new()
	keyboard.pressed=true
	keyboard.keycode=KEY_E
	instance._unhandled_key_input(keyboard)
	ck(instance.selected==0,"E wrap from H03")
	keyboard.keycode=KEY_Q
	instance._unhandled_key_input(keyboard)
	ck(instance.selected==6,"Q wrap to H03")
	await physics_frame
	var direct := dock.get_world_3d().direct_space_state
	# Fixed interior positions lie at least 5 m inside the H03D reserved
	# polygon; absence of ground here is construction state, not ride proof.
	var h03d_void_columns := 0
	for x: float in [-476.,-470.,-464.,-457.,-452.]:
		for z: float in [155.,168.,189.,213.,230.]:
			var sample := direct.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,18,z),Vector3(x,-16,z)))
			ck(sample.is_empty(),"new collision in unbuilt H03D at %.0f,%.0f" % [x,z])
			if sample.is_empty():
				h03d_void_columns += 1
	vp.queue_free()
	await settle()
	ck(ProjectSettings.get_setting("application/run/main_scene")==LAB,"main scene modified")
	ck(change_scene_to_file(LAB)==OK,"Ramp Lab fails to load")
	await settle()
	ck(current_scene.scene_file_path==LAB and blank(current_scene),"main scene leaks closed H03")
	ck(click(current_scene,"Dock practice"),"missing old Dock practice button")
	await settle()
	ck(current_scene.scene_file_path==DOCK and blank(current_scene),"public dock leaks closed H03")
	ck(click(current_scene,"Ramp lab"),"missing old Ramp lab return button")
	await settle()
	ck(current_scene.scene_file_path==LAB and blank(current_scene),"public roundtrip failed")
	print(JSON.stringify({"checks":checks,"errors":errors,"h03d_void_columns":h03d_void_columns,"framing_px":frame,"last_live_entry":current_scene.scene_file_path}))
	quit(0 if errors.is_empty() else 1)

func _good_mesh(node: Node) -> bool:
	if node is MeshInstance3D:
		return node.mesh!=null and node.mesh.get_surface_count()>0
	for child in node.find_children("*","MeshInstance3D",true,false) if node!=null else []:
		if child.mesh!=null and child.mesh.get_surface_count()>0:
			return true
	return false
