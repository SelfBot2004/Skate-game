extends "res://examples/breakwater_r74/n03_compact_batch/terrain.gd"
## Merge only the first P03-side pair; upper recovered P03 remains separate.
const JOIN_ID:="N03P03WestJoin"
const JOINED:=Vector2(277.75,296.50)
const RAMP_IN:=280.
const RAMP_OUT:=294.
const WIDE:=4.48
const TIGHT:=4.19
const JOIN_DIR:="res://examples/breakwater_r74/n03_p03_west_join/"
const OLD_BEFORE:="NorthServiceN03S27775"
const OLD_AFTER:="N03CompactP03Approach"

func _batch_sources()->PackedStringArray:
	var paths:=super._batch_sources().duplicate()
	var a:=paths.find("res://examples/breakwater_r74/road_batch/north_service_phase2.json")
	var b:=paths.find(N03_SPANS)
	if a<0 or b<0:return paths
	paths[a]=JOIN_DIR+"north_service_without_n03_west.json"
	paths[b]=JOIN_DIR+"compact_without_p03.json"
	paths.append(JOIN_DIR+"joined.json")
	return paths

func blend(s:float)->float:
	var t:=clampf(inverse_lerp(RAMP_IN,RAMP_OUT,s),0.,1.)
	return t*t*t*(10.+t*(-15.+6.*t))

func join_cut_at(s:float)->float:
	return lerpf(WIDE,TIGHT,blend(s))

func _batch_center(row:Dictionary,s:float)->Vector3:
	var c:=super._batch_center(row,s)
	if row.id!=JOIN_ID:return c
	var along:=super._batch_center(row,s+.12)-super._batch_center(row,s-.12)
	return c+Vector3(-along.z,0.,along.x).normalized()*1.5*blend(s)

func _batch_y(row:Dictionary,s:float,u:float,span:Vector2)->float:
	if row.id!=JOIN_ID:return super._batch_y(row,s,u,span)
	var physical:=row.duplicate(false)
	physical["left_cut_m"]=join_cut_at(s)
	physical["right_cut_m"]=physical.left_cut_m
	return super._batch_y(physical,s,u,span)

func _batch_xyz(row:Dictionary,s:float,u:float,span:Vector2)->Vector3:
	if row.id!=JOIN_ID:return super._batch_xyz(row,s,u,span)
	var apron:=float(row.left_pave_m)
	var physical:=u
	if absf(u)>apron:
		physical=signf(u)*lerpf(apron,join_cut_at(s),inverse_lerp(apron,WIDE,absf(u)))
	var p:=_batch_xz(row,s,physical)
	return Vector3(p.x,_batch_y(row,s,physical,span),p.y)

func _batch_stations(row:Dictionary,span:Vector2)->Array[float]:
	if row.id!=JOIN_ID:return super._batch_stations(row,span)
	var breaks:Array[float]=[]
	var low:=row.duplicate(false)
	low.id=OLD_BEFORE
	for s:float in super._batch_stations(low,Vector2(277.75,286.75)):
		if s<RAMP_IN:breaks.append(s)
	var west:=row.duplicate(false)
	var middle:Array[float]=super._batch_stations(west,span)
	for s:float in middle:
		if s>=RAMP_IN and s<RAMP_OUT:breaks.append(s)
	var upper:=row.duplicate(false)
	upper.id=OLD_AFTER
	upper.left_cut_m=TIGHT
	upper.right_cut_m=TIGHT
	for s:float in super._batch_stations(upper,Vector2(289.5,296.5)):
		if s>=RAMP_OUT:breaks.append(s)
	return breaks

func _batch_build(row:Dictionary,span:Vector2)->Dictionary:
	if row.id==JOIN_ID and (row.road!="N03" or span!=JOINED or row.section!="maintenance" or not is_equal_approx(float(row.width_m),7.3)):
		return {}
	return super._batch_build(row,span)
