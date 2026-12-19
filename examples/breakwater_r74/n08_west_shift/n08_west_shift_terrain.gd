extends "res://examples/breakwater_r74/road_batch/multi_road_batch_terrain.gd"
const DESIGN := "res://examples/breakwater_r74/n08_west_shift/design.json"
const APPROACH := "N08WestShiftApproach"
const WEST_M := .74

func _west_offset_at(_s:float)->float:
	return WEST_M

func _batch_center(row:Dictionary,s:float)->Vector3:
	var point := super._batch_center(row,s)
	if row.get("id") != APPROACH:
		return point
	var tangent := super._batch_center(row,s+.12)-super._batch_center(row,s-.12)
	var west := Vector2(-tangent.z,tangent.x).normalized()*_west_offset_at(s)
	return point+Vector3(west.x,0.,west.y)
