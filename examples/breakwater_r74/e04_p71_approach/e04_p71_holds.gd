extends "res://examples/breakwater_r74/e01_quay_join/quay_west_holds.gd"

func _cap_spec(terrain:Node,span:Dictionary,terminal:float,side:float,id:String)->Dictionary:
	if span.id=="E04P71Approach" and side<0.:
		var lower:=span.duplicate(false)
		lower.right_cut_m=3.22
		return super._cap_spec(terrain,lower,terminal,side,id)
	return super._cap_spec(terrain,span,terminal,side,id)
