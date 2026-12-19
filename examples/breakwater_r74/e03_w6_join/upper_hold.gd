extends "res://examples/breakwater_r74/road_batch/road_batch_holds.gd"

const ROW:={"id":"E03Outer","road":"E03","section":"right","width_m":7.,"start_m":234.25,"end_m":253.5,
	"left_pave_m":3.84,"right_pave_m":5.46,"left_cut_m":4.33,"right_cut_m":6.11}

func _install()->void:
	var t:=get_parent().get_node("R74Terrain")
	if closed_ready or not t.wide_link_ready:return
	var cap:=_cap_spec(t,ROW,253.5,1.,"E03OuterEndHold")
	if cap.is_empty():return
	_material(_metal,Color("#435354"),.51,.71)
	_material(_zinc,Color("#96a4a7"),.61,.59)
	_material(_warning,Color("#cd9c4f"),.06,.73)
	_material(_dark,Color("#303b3c"),.21,.65)
	native_prefix="road_batch"
	route="E03"
	_network_panel(cap)
	closed_ready=installed.size()==1
