extends "res://examples/breakwater_r74/road_batch/road_batch_holds.gd"
## Preserve full prior south bound and size the new north panel exactly
## to the apron width actually constructed at the held approach.
func _cap_spec(terrain:Node,span:Dictionary,terminal:float,side:float,id:String)->Dictionary:
	var selected:=span.duplicate()
	if side<0.:
		# Positive native u points west; endpoint taper is still constant.
		selected.left_cut_m=terrain._e05_positive_cut(terminal)
	var spec:=super._cap_spec(terrain,selected,terminal,side,id)
	if side>0. and not spec.is_empty():
		# Immutable old distal panel uses the original network installer
		# datum and one full width at s72.09; no recenter/reseat in XYZ.
		if absf(spec.station-(terminal-.16))>.0001: return {}
		var bottom:=INF
		for ratio:float in [-1.,-.85,-.60,-.30,0.,.30,.60,.85,1.]:
			bottom=minf(bottom,terrain.n08_south_surface_y(spec.station,6.11*ratio))
		spec.bottom=bottom-.195
	return spec
