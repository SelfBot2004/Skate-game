extends "res://examples/breakwater_r74/n12_west_approach/n12_west_caps.gd"
func _cap_spec(terrain:Node,span:Dictionary,terminal:float,side:float,id:String)->Dictionary:
	if span.id=="N10StaffParkingHeld":
		span=span.duplicate()
		span.left_cut_m=3.04
		span.right_cut_m=3.04
	return super._cap_spec(terrain,span,terminal,side,id)
