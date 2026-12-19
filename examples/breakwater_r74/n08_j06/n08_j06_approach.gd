extends "res://examples/breakwater_r74/terrain/n08_join_trial.gd"
## One closed first N08 approach, exact old surveyed axis/pavement.
## J06 and coupled J15/PC15 remain unbuilt.
const NEW_SPAN := Vector2(13.75,72.25)
const NAME := "N08J06"
const SHELL_START_M := .18
const START_TAPER := 15.50
const OLD_EDGE := 17.75
var road_rows:Array[Dictionary] = []

func _ready() -> void:
	n08_south_spans=[NEW_SPAN]
	# The inherited join's _ready seeds its own span; set our authoritative
	# row within the surveyed prepare/geometry hooks instead.
	super._ready()
	if n08_south_installed:
		road_rows.append({"id":NAME,"road":"N08","start_m":NEW_SPAN.x,"end_m":NEW_SPAN.y,
			"left_cut_m":E05_CUT,"right_cut_m":E05_CUT,"width_m":7.})
		stats["n08_j06_native_added_m"]=4.

func _n08_span() -> Vector2:
	return NEW_SPAN

func _e05_paving_prefix() -> String:
	return NAME

func _e05_span_stat() -> String:
	return "n08_j06_closed_contiguous_m"

func _e05_west_prepare() -> bool:
	n08_south_spans=[NEW_SPAN]
	if not super._e05_west_prepare(): return false
	var jaw:=false
	var pa:=false
	for rec:Dictionary in load_json(P75_TRAFFIC).get("junctions",[]):
		if rec.id=="J15":
			_n08_point(Vector2(rec.point_xz[0],rec.point_xz[1]),8.)
			jaw=true
	for rec:Dictionary in load_json(P75_TRAFFIC).get("physical_crossing_candidates",[]):
		if rec.id=="PC15":
			for ends:Array in rec.ends:
				if not _n08_guard(ends,6.): return false
			pa=true
	return jaw and pa

func _e05_positive_apron(s:float) -> float:
	var t:=clampf((s-START_TAPER)/(OLD_EDGE-START_TAPER),0.,1.)
	var q:=t*t*t*(10.+t*(-15.+6.*t))
	return lerpf(E05_HALF+N02_KERB_M+SHELL_START_M,E05_PAVE,q)

func _e05_positive_cut(s:float) -> float:
	var apron:=_e05_positive_apron(s)
	# Begin at the same narrow authorised maintenance width as the north
	# generic road kit, and recover exact prior width by the old cap plane.
	return clampf(apron+.49+.16*clampf((apron-(E05_HALF+N02_KERB_M+SHELL_START_M))/(E05_PAVE-(E05_HALF+N02_KERB_M+SHELL_START_M)),0.,1.),4.33,E05_CUT)

func _n08_retriangulate_south(span:Vector2) -> bool:
	return span==NEW_SPAN

func _e05_west_stations(span:Vector2) -> Array[float]:
	var rows:=super._e05_west_stations(span)
	for s:float in [15.625,15.75,15.875,16.125,16.25,16.375,16.625,16.75,16.875,17.125,17.25,17.375,17.625,OLD_EDGE]:
		var use:=true
		for r:float in rows:
			if absf(r-s)<.010:
				use=false
				break
		if use:rows.append(s)
	rows.sort()
	return rows

func batch_center_at(_id:String,s:float) -> Vector3:
	return n08_south_center_at(s)

func batch_right_at(_id:String,s:float) -> Vector2:
	return n08_south_right_at(s)

func batch_surface_y(_id:String,s:float,u:float) -> float:
	return n08_south_surface_y(s,u)
