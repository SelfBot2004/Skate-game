extends Node3D

const IDS := ["practice", "metro_park", "summit_park", "street_district"]

func _ready() -> void:
	if not has_node("Overview"):
		return
	var selection := "practice"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--map="):
			var wanted := arg.trim_prefix("--map=")
			if IDS.has(wanted):
				selection = wanted
	var course := assemble(selection)
	var centre: Vector3 = course.spawn_point(0)
	var eye := get_node("Overview") as Camera3D
	eye.position = centre + Vector3(28, 48, 58)
	eye.look_at(centre + Vector3(0,0,12))

func assemble(selection: String) -> Node3D:
	var course: Node3D
	match selection:
		"metro_park", "summit_park": course = preload("res://scripts/sandbox_park.gd").new()
		"street_district": course = preload("res://scripts/street_district.gd").new()
		_: course = preload("res://scripts/practice_plaza.gd").new()
	add_child(course)
	if selection in ["metro_park", "summit_park"]:
		course.build(selection)
	else:
		course.build()
	return course
