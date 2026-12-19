extends "res://examples/breakwater_r74/terrain/n04_basin_terrain.gd"
## Closed local trial only. Keep VA-Y04, Y05, crossings and outside gates separate.
const N04_JOIN:=Vector2(17.,65.)
func _ready()->void:
	n04_spans.assign([N04_JOIN,Vector2(76.,110.),Vector2(139.,165.)])
	super._ready()

func _basin_road_configuration()->Dictionary:
	var c:=super._basin_road_configuration()
	c.prefixes=["N04Y05Join","N04Arm3","N04Arm4"]
	return c

func _n04_blend(s:float)->float:
	return smoothstep(19.75,27.,s)*(1.-smoothstep(35.,44.,s))

func basin_road_center_at(s:float)->Vector3:
	var c:=super.basin_road_center_at(s)
	var weight:=_n04_blend(s)
	if weight<=0.:return c
	var d:=super.basin_road_center_at(s+.12)-super.basin_road_center_at(s-.12)
	return c+.90*weight*Vector3(-d.z,0.,d.x).normalized()

func _basin_cut(s:float,side:float)->float:
	if side>=0.:return super._basin_cut(s,side)
	return lerpf(super._basin_cut(s,side),4.04,_n04_blend(s))

func _basin_pave(s:float,side:float)->float:
	if side>=0.:return super._basin_pave(s,side)
	return lerpf(super._basin_pave(s,side),3.84,_n04_blend(s))
