extends "res://examples/breakwater_r74/e01_quay_join/e01_quay_terrain.gd"
## Exact same approved E02 section and survey profile, with the former
## internal feather closures replaced by one ordinary road surface.
const E02_JOIN_ID:="E02LowerJoin"
const E02_ORIGINAL_LO:=Vector2(10.,17.)
const E02_ORIGINAL_HI:=Vector2(22.25,31.)
const E02_JOIN:=Vector2(10.,31.)

func _batch_stations(row:Dictionary,span:Vector2)->Array[float]:
	if row.id!=E02_JOIN_ID:return super._batch_stations(row,span)
	var lower:=row.duplicate(false)
	var upper:=row.duplicate(false)
	lower.id="E02Lower"
	upper.id="E02Upper"
	# Pin the exact old mesh stations outside the gap, including the special
	# phase-split around the reproducible old E02Upper short-ray seam.
	var rows:Array[float]=[]
	for at:float in super._batch_stations(lower,E02_ORIGINAL_LO):
		if at<=17.:rows.append(at)
	var middle:=super._batch_stations(upper,span)
	for at:float in middle:
		if at>17. and at<22.25 and at-rows[-1]>=.010 and at<22.24:rows.append(at)
	for at:float in super._batch_stations(upper,E02_ORIGINAL_HI):
		if at>=22.25:rows.append(at)
	return rows

func _batch_build(row:Dictionary,span:Vector2)->Dictionary:
	if row.id==E02_JOIN_ID and (row.road!="E02" or not span.is_equal_approx(E02_JOIN)
		or not is_equal_approx(float(row.width_m),7.3) or row.section!="right"):
		return {}
	return super._batch_build(row,span)

func _batch_center(row:Dictionary,s:float)->Vector3:
	var survey:=super._batch_center(row,s)
	if row.id!=E02_JOIN_ID or s<=17. or s>=22.25:return survey
	# The surveyed s20 corner pin is too tight for the unchanged complete
	# public cross section. Smooth only the missing joint, with original
	# position/tangent at both tie-ins. Retain surveyed vertical grade.
	const LEN:=5.25
	const H:=.01
	var a:=super._batch_center(row,17.)
	var b:=super._batch_center(row,22.25)
	var d0:=(super._batch_center(row,17.+H)-super._batch_center(row,17.-H))*(LEN/(2.*H))
	var d1:=(super._batch_center(row,22.25+H)-super._batch_center(row,22.25-H))*(LEN/(2.*H))
	var v:=(s-17.)/LEN
	var v2:=v*v
	var v3:=v2*v
	var p:=(2.*v3-3.*v2+1.)*a+(v3-2.*v2+v)*d0+(-2.*v3+3.*v2)*b+(v3-v2)*d1
	p.y=survey.y
	return p

func _batch_right(row:Dictionary,s:float)->Vector2:
	if row.id==E02_JOIN_ID:
		# On the adjoining retained hard surface, retain the original normal
		# even when a finite-difference tangent would look into the infill.
		var d:Vector3
		if s<=17. or s>=22.25:
			d=super._batch_center(row,s+.12)-super._batch_center(row,s-.12)
		elif s<17.12 or s>22.13:
			d=_batch_center(row,s+.01)-_batch_center(row,s-.01)
		else:
			d=_batch_center(row,s+.12)-_batch_center(row,s-.12)
		return Vector2(-d.z,d.x).normalized()
	return super._batch_right(row,s)
