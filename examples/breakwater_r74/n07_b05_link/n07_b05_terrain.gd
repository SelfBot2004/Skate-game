extends "res://examples/breakwater_r74/n12_west_approach/n12_west_approach.gd"
## A local S-offset avoids touching the existing B05 pedestrian easement.
const N07:="N07B05Continuous"
func ease01(t0:float)->float:
	var t:=clampf(t0,0.,1.)
	return t*t*t*(10.+t*(-15.+6.*t))
func _batch_center(row:Dictionary,s:float)->Vector3:
	var p:=super._batch_center(row,s)
	if row.id==N07:
		p.x+=.95*(ease01((s-65.)/8.75)-ease01((s-76.5)/9.))
	return p
func _batch_pave_at(row:Dictionary,side:float,s:float)->float:
	if row.id==N07 and side>=0.:
		return lerpf(3.34,float(row.left_pave_m),ease01((s-75.)/3.25))
	return super._batch_pave_at(row,side,s)
func _batch_cut_at(row:Dictionary,side:float,s:float)->float:
	if row.id!=N07:return super._batch_cut_at(row,side,s)
	if side>=0.:
		return lerpf(3.83,float(row.left_cut_m),ease01((s-75.)/3.25))
	return 3.83-.35*(ease01((s-70.)/3.)-ease01((s-77.)/4.))
func _batch_stations(row:Dictionary,span:Vector2)->Array[float]:
	if row.id!=N07:return super._batch_stations(row,span)
	var old1:=row.duplicate(false)
	old1.id="N07StoreLaneWest"
	old1.left_pave_m=3.34
	old1.left_cut_m=3.83
	var old2:=row.duplicate(false)
	old2.id="N07TransitShedReturn"
	var result:Array[float]=[]
	for s:float in super._batch_stations(old1,Vector2(16.25,72.)):
		if s<=64.5:result.append(s)
	for s:float in super._batch_stations(row,span):
		if s>64.5 and s<86.:result.append(s)
	for s:float in super._batch_stations(old2,Vector2(78.25,101.5)):
		if s>=86.:result.append(s)
	return result
