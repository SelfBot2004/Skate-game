extends SceneTree
## Cross-check plan evidence against the actual E02 Godot interpolation code.
const E02 := preload("res://examples/breakwater_r74/terrain/e02_closed_road_terrain.gd")
const EVIDENCE := "res://docs/breakwater-docks/qa/j17-north-alignment.json"


func _initialize() -> void:
	var record: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(EVIDENCE))
	var north: Dictionary = record.north_frame
	var sample := E02.new()
	# Match E02 source/override selection without running world generation.
	for profile_path: String in [sample.TERRAIN, sample.OVERLAY]:
		var src: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(profile_path))
		for profile: Dictionary in src.get("road_profiles", src.get("terrain_profile_overrides", [])):
			if profile.id == "E02":
				sample._e02_profile = profile.stations_m_x_z_y
	if sample._e02_profile.is_empty():
		sample.free()
		push_error("Missing native E02 source profile")
		quit(1)
		return
	var s: float = north.chainage_m
	var p := Vector2(north.xz[0], north.xz[1])
	var across := Vector2(north.inward_xz[1] * -1.0, north.inward_xz[0])
	var worst_m := 0.0
	for n in range(-40, 41):
		var offset: float = n * north.half_width_m / 40.0
		# Plan inward faces toward decreasing chainage at the north cap.
		worst_m = maxf(worst_m, sample._e02_xz(s, -offset).distance_to(p + across * offset))
	var error_y := absf(sample.e02_center_at(s).y - north.datum_y_m)
	sample.free()
	print("J17_NORTH_AUTHORED_FRAME ", JSON.stringify({
		"native_cross_section_samples": 81, "max_xz_error_m": worst_m,
		"centre_height_error_m": error_y, "closed": true}))
	quit(0 if worst_m <= 0.00010 and error_y < 0.00001 else 1)
