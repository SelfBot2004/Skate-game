extends "res://examples/breakwater_r74/road_batch/road_batch_holds.gd"
## Recreate the same named outside barriers, with the exact retained edge
## width at each end. The two former internal panels are no longer needed.
func _cap_spec(terrain:Node,span:Dictionary,terminal:float,side:float,id:String)->Dictionary:
	if span.id!="N03P03WestJoin":
		return super._cap_spec(terrain,span,terminal,side,id)
	var fit:=span.duplicate(false)
	fit["left_cut_m"]=terrain.join_cut_at(terminal)
	fit["right_cut_m"]=fit.left_cut_m
	var outer:="NorthServiceN03S27775StartHold" if side<0. else "N03CompactP03ApproachEndHold"
	return super._cap_spec(terrain,fit,terminal,side,outer)
