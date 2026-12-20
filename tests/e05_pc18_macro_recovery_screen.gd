extends SceneTree
## Read-only compact source screen, no physics host or scene mount.
const Road = preload("res://examples/breakwater_r74/e05_west_reach/e05_west_reach_terrain.gd")
const S := 48.505
const GRADE := .053
const U := [-5.46,-3.66,-3.5,-1.85,0.,1.85,3.5,3.66,5.46]

func _initialize() -> void:
	var road := Road.new()
	road.grid=road.load_json(road.TERRAIN).get("grid",{})
	if not road._e05_west_prepare():
		road.free()
		quit(2)
		return
	var samples: Array = []
	var lengths: Array[float] = [1.25,1.75,2.25,3.25,4.25,5.25]
	var offsets: Array = U
	if "--stagger" in OS.get_cmdline_user_args():
		lengths.clear()
		for i in range(1,211):
			lengths.append(i*.025)
		offsets = [-5.46,-5.235,-5.01,-4.785,-4.56,-4.335,-4.11,-3.885,-3.66,-3.529,-3.5]
	for length: float in lengths:
		var per_row: Array = []
		var worst := 0.
		for u: float in offsets:
			var a := road._e05_west_xyz(S,u,Vector2(10.,S))
			var xz := road._e05_west_xz(S+length,u)
			var end_y: float = road.macro_y(xz)
			var d := Vector2(a.x,a.z).distance_to(xz)
			var slope := absf(end_y-a.y)/d
			worst=maxf(worst,slope)
			per_row.append({"u_m":u,"start_xz":[a.x,a.z],"end_xz":[xz.x,xz.y],
				"start_y_m":a.y,"end_y_m":end_y,"chord_m":d,"average_grade_pct":slope*100.})
		samples.append({"length_m":length,"worst_chord_grade_pct":worst*100.,
			"station_linear_minimum_within_limit":worst<=GRADE,"rows":per_row})
	road.free()
	print("E05_PC18_MACRO_RECOVERY "+JSON.stringify({"scope":"actual source macro_y; necessary chord grades only; no mounted floor, no credit","hard_end_s_m":S,"grade_limit_pct":GRADE*100.,"samples":samples}))
	quit(0)
