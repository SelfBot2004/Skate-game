extends "res://examples/breakwater_r74/terrain/e05_west_recovered.gd"
## Opt-in extension of the stage-1 road only. Original centre, profile, cross-section
## and hard-surface tessellation are retained. Both new terminal screens stay shut.
const LEGACY := Vector2(12.25,27.75)
const REACH := Vector2(10.,31.)

func _e05_span_stat()->String:
	return "e05_west_guarded_reach_m"

func _e05_west_prepare()->bool:
	if not super._e05_west_prepare():
		return false
	var found:=false
	for road:Dictionary in load_json(P75_TRAFFIC).get("roads",[]):
		if road.road!="E05":
			continue
		found=true
		for row:Dictionary in road.sections:
			if row.type=="hold" and float(row.to_m)>REACH.x-N02_CAP_M and float(row.from_m)<REACH.y+N02_CAP_M:
				return false
	if not found:
		return false
	e05_west_spans=[REACH]
	return true

func _e05_west_stations(span:Vector2)->Array[float]:
	if span!=REACH:
		return super._e05_west_stations(span)
	var revised:Array[float]=[]
	# Keep every hard pin from the earlier footprint (including former hard
	# ends), but don't inherit the old faces sloping down into the macro floor.
	for s:float in super._e05_west_stations(span):
		if s<LEGACY.x:
			revised.append(s)
	for s:float in super._e05_west_stations(LEGACY):
		if s>=LEGACY.x and s<=LEGACY.y:
			revised.append(s)
	for s:float in super._e05_west_stations(span):
		if s>LEGACY.y:
			revised.append(s)
	return revised
