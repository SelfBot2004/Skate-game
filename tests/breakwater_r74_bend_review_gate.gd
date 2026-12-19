extends SceneTree

const Review := "res://examples/breakwater_r74/review/BreakwaterBendReview.tscn"
const HeldScene := "res://examples/breakwater_r74/BreakwaterR74BendQA.tscn"
var errors: Array[String] = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, issue: String) -> void:
	checks += 1
	if not ok:
		errors.append(issue)

func run() -> void:
	var packed := load(Review) as PackedScene
	if packed == null:
		quit(1)
		return
	var instance := packed.instantiate()
	var sub := SubViewport.new()
	sub.size = Vector2i(1280, 720)
	sub.world_3d = World3D.new()
	root.add_child(sub)
	sub.add_child(instance)
	await process_frame
	check(instance.stations.size() == 6, "expected six stations")
	check(instance.district.resource_path == HeldScene, "wrong candidate source")
	var dock: Node = instance.produced_district
	check(dock.find_children("MacroFormationCollision", "", true, false).size() == 1, "duplicate terrain owner")
	check(dock.get_node("R74Terrain").get("bend_generated") == true, "submitted bend did not generate")
	check(dock.find_children("BendPavement","MeshInstance3D",true,false).size() == 1, "bend pavement missing or duplicated")
	var stop := get_nodes_in_group("k316_bend_terminal_guard").filter(func(n):return dock.is_ancestor_of(n))
	var bowl := get_nodes_in_group("k316_bend_bowl_guard").filter(func(n):return dock.is_ancestor_of(n))
	check(stop.size() == 1 and stop[0] is StaticBody3D, "closed bend end guard missing")
	check(bowl.size() >= 2 and bowl.all(func(n):return n is StaticBody3D), "closed bend bowl-side guards missing")
	var notices: Dictionary = {}
	for child in dock.find_children("*","Label3D",true,false):
		var label := child as Label3D
		if label.text in ["N02 CROSSING CLOSED","BOWL CLOSED","10 km/h\nSHARED PATH"]:
			notices[label.text] = label
	var end_warning := notices.get("N02 CROSSING CLOSED") as Label3D
	var bowl_warning := notices.get("BOWL CLOSED") as Label3D
	check(end_warning != null and end_warning.global_basis.z.dot(Vector3(-1,0,1).normalized()) > .95, "terminal board does not face oncoming path")
	check(bowl_warning != null and bowl_warning.global_basis.z.dot(Vector3.FORWARD) > .95, "bowl notice does not face path-side approach")
	check(dock.find_children("*", "CharacterBody3D", true, false).is_empty(), "viewer unexpectedly spawned rider")
	check(sub.get_camera_3d() == instance.camera, "wrong active review camera")
	var direct_cameras := instance.get_children().filter(func(n):return n is Camera3D)
	check(direct_cameras.size() == 1, "viewer added redundant camera")
	check(instance.find_children("*", "CollisionObject3D", true, false).size() == dock.find_children("*", "CollisionObject3D", true, false).size(), "viewer added collision")
	check(instance.controls[5].text == "Bend QA", "missing bend tab")
	check(instance.panel_title.text == "Breakwater Docks", "default station changed")
	instance.controls[5].pressed.emit()
	check(instance.selected == 5 and instance.controls[5].button_pressed, "bend tab selection")
	check(instance.panel_note.text.contains("before N02 / PC12") and instance.panel_note.text.contains("holds the bowl branch"), "hold copy missing")
	var visible_rect := sub.get_visible_rect().grow(-24)
	var points: Array[Vector3] = [Vector3(-230,0.8,168), Vector3(-227.5,0.8,162.5), Vector3(-215,0.8,157.5), Vector3(-211.3,0.8,153.8)]
	var frame: Array = []
	for p in points:
		var pos: Vector2 = instance.camera.unproject_position(p)
		frame.append([pos.x,pos.y])
		check(not instance.camera.is_position_behind(p), "bend anchor behind camera")
		check(visible_rect.has_point(pos), "bend anchor outside camera frame")
	var next := InputEventKey.new()
	next.keycode = KEY_E
	next.pressed = true
	instance._unhandled_key_input(next)
	check(instance.selected == 0, "E shortcut does not wrap")
	next.keycode = KEY_Q
	instance._unhandled_key_input(next)
	check(instance.selected == 5, "Q shortcut does not wrap")
	print(JSON.stringify({"checks":checks,"errors":errors,"framing_px":frame,"review_source":HeldScene}))
	quit(0 if errors.is_empty() else 1)
