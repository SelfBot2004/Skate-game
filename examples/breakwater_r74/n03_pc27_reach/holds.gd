extends "res://examples/breakwater_r74/network_holds/network_road_holds.gd"
## The only moved end is fitted to its compact formation, original other widths unchanged.
func _network_panel(spec:Dictionary) -> void:
	if spec.id == "N03Section05EndHold":
		var xz:Vector2=spec.xz
		var n:Vector2=spec.axis
		var f:=Vector2(-n.y,n.x)*DEPTH*.5
		var half:=4.48+.05
		spec.width=2.*half
		spec.footprint=PackedVector2Array([xz-n*half-f,xz+n*half-f,xz+n*half+f,xz-n*half+f])
		var y:=INF
		for ratio:float in [-1.,-.85,-.60,-.30,0.,.30,.60,.85,1.]:
			y=minf(y,get_parent().get_node("R74Terrain").n03_surface_y(spec.station,4.48*ratio))
		spec.bottom=y-.195
	super._network_panel(spec)
