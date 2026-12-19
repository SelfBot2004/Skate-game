extends "res://examples/breakwater_r74/road_batch/road_batch_holds.gd"
func _cap_spec(terrain:Node,span:Dictionary,terminal:float,side:float,id:String)->Dictionary:
	if span.id=="ConnectorN12S01675" and side<0.:
		span=span.duplicate()
		span.left_cut_m=3.83
	return super._cap_spec(terrain,span,terminal,side,id)
