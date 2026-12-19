extends "res://examples/breakwater_r74/n12_west_approach/n12_west_approach.gd"
## Return to the original J14 approach axis and cross-section before its stop.
const TARGET := "N06ServiceBeforeJ14"

func _return_ratio(s:float)->float:
	var t:=clampf((s-79.5)/8.75,0.,1.)
	return t*t*t*(10.+t*(-15.+6.*t))

func _batch_center(row:Dictionary,s:float)->Vector3:
	var c:=super._batch_center(row,s)
	if row.id!=TARGET:return c
	var v:=super._batch_center(row,s+.12)-super._batch_center(row,s-.12)
	return c+Vector3(-v.z,0.,v.x).normalized()*(1.5*(1.-_return_ratio(s)))

func _batch_pave_at(row:Dictionary,side:float,s:float)->float:
	var original:=super._batch_pave_at(row,side,s)
	return lerpf(3.84,original,_return_ratio(s)) if row.id==TARGET else original

func _batch_cut_at(row:Dictionary,side:float,s:float)->float:
	var original:=super._batch_cut_at(row,side,s)
	return lerpf(4.04,original,_return_ratio(s)) if row.id==TARGET else original

func _batch_stations(row:Dictionary,span:Vector2)->Array[float]:
	if row.id!=TARGET:return super._batch_stations(row,span)
	var out:Array[float]=[]
	var old:=super._batch_stations(row,Vector2(81.75,90.25))
	var keep:=INF
	for s:float in old:
		if s>=88.5:
			keep=s
			break
	for s:float in super._batch_stations(row,span):
		if s<keep-.0001:out.append(s)
	for s:float in old:
		if s>=keep:out.append(s)
	return out
