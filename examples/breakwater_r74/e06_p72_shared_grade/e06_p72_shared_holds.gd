extends "res://examples/breakwater_r74/road_batch/road_batch_holds.gd"
## One road-end closure plus a distinct driveway-mouth closure before the
## original P72 parking polygon. Both belong only to the opt-in trial.
const ROW:={"id":"E06P72Shared","road":"E06","section":"right","width_m":5.50,"start_m":9.75,"end_m":55.75,
	"left_pave_m":3.02,"right_pave_m":4.71,"left_cut_m":3.21,"right_cut_m":5.36}

func _install()->void:
	var t:=get_parent().get_node("R74Terrain")
	if closed_ready or not t.shared_ready:return
	var end:=_cap_spec(t,ROW,55.75,1.,"E06P72SharedEndHold")
	if end.is_empty():return
	var c:Vector3=t.r401_central_center_at(50.)
	var u:Vector2=t.r401_central_right_at(50.)
	var axis:=Vector2(u.y,-u.x)
	var here:=Vector2(c.x,c.z)+u*3.61
	var front:=u*.09
	var half:=2.38
	var outline:=PackedVector2Array([here-axis*half-front,here+axis*half-front,here+axis*half+front,here-axis*half+front])
	for guard:Dictionary in t._r401_central_reservations:
		if not Geometry2D.intersect_polygons(end.footprint,guard.points).is_empty() or not Geometry2D.intersect_polygons(outline,guard.points).is_empty():
			return
	if Geometry2D.intersect_polygons(outline,t.throat_plan).size()!=1:return
	var low:=INF
	for ds:float in [-2.38,-1.19,0.,1.19,2.38]:
		for du:float in [3.52,3.61,3.70]:
			low=minf(low,t.r401_central_surface_y(50.+ds,du))
	var drive:={"id":"P72DrivewayMouthHold","road":"P72-D","span_id":"P72-D","xz":here,"station":50.,"axis":axis,"bottom":low-.16,
		"terminal":50.,"footprint":outline,"width":2.*half}
	_material(_metal,Color("#435354"),.51,.71)
	_material(_zinc,Color("#96a4a7"),.61,.59)
	_material(_warning,Color("#cd9c4f"),.06,.73)
	_material(_dark,Color("#303b3c"),.21,.65)
	native_prefix="road_batch"
	route="E06"
	_network_panel(end)
	route="P72-D"
	_network_panel(drive)
	closed_ready=installed.size()==2
