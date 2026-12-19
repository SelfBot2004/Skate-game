extends "res://examples/breakwater_r74/network_holds/network_road_holds.gd"
## Exact private asymmetric fit. Keep both terminals across the actual road/feather.
func _network_panel(spec:Dictionary) -> void:
	var t:Node=get_parent().get_node("R74Terrain")
	var n:Vector2=spec.axis
	var center:Vector2=spec.xz+n*.89
	var axis:=Vector2(-n.y,n.x)
	var half:=5.27
	var footprint:=PackedVector2Array([center-n*half-axis*DEPTH*.5,center+n*half-axis*DEPTH*.5,center+n*half+axis*DEPTH*.5,center-n*half+axis*DEPTH*.5])
	for reserve:Dictionary in t._e03_j17_approach_reservations:
		if not Geometry2D.intersect_polygons(footprint,reserve.points).is_empty():return
	spec.xz=center
	spec.width=2.*half
	spec.footprint=footprint
	var s:float=spec.station
	for i in range(15):
		spec.bottom=minf(spec.bottom,t.e03_j17_approach_surface_y(s,lerpf(-4.33,6.11,float(i)/14.))-.195)
	super._network_panel(spec)
