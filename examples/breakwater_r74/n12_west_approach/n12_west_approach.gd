extends "res://examples/breakwater_r74/road_batch/multi_road_batch_terrain.gd"
## Surveyed N12 west approach; true same-axis extension, isolated and physically capped.
const WEST:="ConnectorN12S01675"
func blend(s:float)->float:
	var t:=clampf((s-15.)/1.75,0.,1.)
	return t*t*t*(10.+t*(-15.+6.*t))
func _batch_pave_at(row:Dictionary,side:float,s:float)->float:
	if row.id!=WEST or side<0.:return super._batch_pave_at(row,side,s)
	return lerpf(3.34,row.left_pave_m,blend(s))
func _batch_cut_at(row:Dictionary,side:float,s:float)->float:
	if row.id!=WEST or side<0.:return super._batch_cut_at(row,side,s)
	return lerpf(3.83,row.left_cut_m,blend(s))

func _batch_stations(row:Dictionary,span:Vector2)->Array[float]:
	if row.id!=WEST:return super._batch_stations(row,span)
	var joined:=super._batch_stations(row,span)
	var old:=super._batch_stations(row,Vector2(16.75,39.5))
	var kept:Array[float]=[]
	for s:float in joined:
		if s<16.75:kept.append(s)
	for s:float in old:
		if s>=16.75:kept.append(s)
	return kept
