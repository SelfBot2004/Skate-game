extends "res://examples/breakwater_r74/road_batch/road_batch_holds.gd"

const END_ROW:={"id":"E06P72Approach","road":"E06","section":"right","width_m":5.50,"start_m":9.75,"end_m":45.5,
	"left_pave_m":3.02,"right_pave_m":4.71,"left_cut_m":3.21,"right_cut_m":5.36}

func _install()->void:
	var t:=get_parent().get_node("R74Terrain")
	if closed_ready or not t.extension_ready:return
	var cap:=_cap_spec(t,END_ROW,45.5,1.,"E06P72ApproachEndHold")
	if cap.is_empty():return
	for guard:Dictionary in t._r401_central_reservations:
		if not Geometry2D.intersect_polygons(cap.footprint,guard.points).is_empty():return
	_material(_metal,Color("#435354"),.51,.71)
	_material(_zinc,Color("#96a4a7"),.61,.59)
	_material(_warning,Color("#cd9c4f"),.06,.73)
	_material(_dark,Color("#303b3c"),.21,.65)
	native_prefix="road_batch"
	route="E06"
	_network_panel(cap)
	closed_ready=installed.size()==1
