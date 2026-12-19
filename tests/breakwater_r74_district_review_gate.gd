extends SceneTree

const Base := preload("res://examples/breakwater_r74/BreakwaterR74K316NorthQAPreview.tscn")
const Review := preload("res://examples/breakwater_r74/review/district_review.gd")
var findings := PackedStringArray()
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, issue: String) -> void:
	checks += 1
	if not ok:
		findings.append(issue)

func run() -> void:
	var view := Review.new()
	var args := OS.get_cmdline_user_args()
	view.district = Base if args.is_empty() else load(args[0])
	root.add_child(view)
	await process_frame
	if not is_instance_valid(view.camera):
		printerr("No review camera")
		quit(1)
		return
	check(view.produced_district is Node3D,"3D district missing")
	check(view.controls.size()==5,"route controls missing")
	check(view.get_viewport().get_camera_3d()==view.camera,"camera ownership")
	for index: int in [0,4,1,3,2,0]:
		view.controls[index].pressed.emit()
		check(view.selected==index,"button selection")
		check(view.controls[index].button_pressed,"button selected state")
		check(view.panel_title.text==Review.STOPS[index].title and view.panel_note.text==Review.STOPS[index].note,"selection copy")
		check(view.camera.global_position==Review.STOPS[index].eye and is_equal_approx(view.camera.size,Review.STOPS[index].size),"camera pose")
		var start := view.camera.global_position
		var target: Vector3 = Review.STOPS[index].target
		check((-view.camera.global_basis.z).dot(start.direction_to(target))>.99999,"camera points at named stop")
		check(not view.camera.is_position_behind(target),"target behind camera")
	view.select_stop(-1)
	check(view.selected==0,"negative index changed stop")
	view.select_stop(5)
	check(view.selected==0,"excess index changed stop")
	var next := InputEventKey.new()
	next.keycode = KEY_E
	next.pressed = true
	view._unhandled_key_input(next)
	check(view.selected==1,"E shortcut")
	next.keycode = KEY_Q
	view._unhandled_key_input(next)
	check(view.selected==0,"Q shortcut")
	view._unhandled_key_input(next)
	check(view.selected==4,"Q wraps")
	check(view.get_children().filter(func(n):return n is Camera3D).size()==1,"viewer created duplicate cameras")
	check(view.find_children("*","CollisionObject3D",true,false).size()==view.produced_district.find_children("*","CollisionObject3D",true,false).size(),"viewer added collision")
	print(JSON.stringify({"checks":checks,"errors":findings,"stations":5,"district":view.district.resource_path}))
	quit(0 if findings.is_empty() else 1)
