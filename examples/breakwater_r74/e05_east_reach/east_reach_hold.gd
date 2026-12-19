extends "res://examples/breakwater_r74/road_batch/road_batch_holds.gd"

const END_ROW:={"id":"E05EastReach","road":"E05","section":"maintenance","width_m":7.0,"start_m":122.,"end_m":177.5,
	"left_pave_m":3.84,"right_pave_m":3.72,"left_cut_m":4.33,"right_cut_m":3.85}

func _install()->void:
	var t:=get_parent().get_node("R74Terrain")
	if closed_ready or not t.reach_ready:return
	var cap:=_cap_spec(t,END_ROW,177.5,1.,"E05EastReachEndHold")
	if cap.is_empty():return
	for guard:Dictionary in t._e05_west_reservations:
		if Geometry2D.intersect_polygons(cap.footprint,guard.points).size()>0:return
	_material(_metal,Color("#435354"),.51,.71)
	_material(_zinc,Color("#96a4a7"),.61,.59)
	_material(_warning,Color("#cd9c4f"),.06,.73)
	_material(_dark,Color("#303b3c"),.21,.65)
	native_prefix="road_batch"
	route="E05"
	_network_panel(cap)
	closed_ready=installed.size()==1
