extends "res://examples/breakwater_r74/road_batch/road_batch_holds.gd"
func _cap_spec(terrain:Node,span:Dictionary,terminal:float,side:float,id:String)->Dictionary:
	if span.id=="N05ShedContinuous" and side<0.:
		span=span.duplicate()
		span.left_cut_m=3.29
		span.right_cut_m=3.29
	return super._cap_spec(terrain,span,terminal,side,id)
