extends "res://examples/breakwater_r74/road_batch/multi_road_batch_terrain.gd"
const TARGET := "R401P74HeldAccess"
const INPUT := "res://examples/breakwater_r74/p74_held_access/west_p74.json"
# Increasing chainage points north. Negative signed offset is toward P74.
# Flush 5.5m road-side throat, 1m runouts to the full-height kerb.
const DRIVE := Vector2(77.5,83.0)

func _batch_sources() -> PackedStringArray:
	var paths:=super._batch_sources()
	if not INPUT in paths: paths.append(INPUT)
	return paths

func _batch_stations(row:Dictionary,span:Vector2) -> Array[float]:
	var slices:=super._batch_stations(row,span)
	if row.id==TARGET:
		# Shorter longitudinal quads track the true 1m drop transition
		# and terrain-dependent shoulder fall; leave all other spans untouched.
		for j:int in range(ceili((span.x-1.25)*8.),floori((span.y+1.25)*8.)+1):
			var at:=j/8.
			if slices.all(func(x:float):return absf(x-at)>=.014): slices.append(at)
		for at:float in [DRIVE.x-1.,DRIVE.x,DRIVE.y,DRIVE.y+1.]:
			if not at in slices: slices.append(at)
		slices.sort()
	return slices

func _batch_y(row:Dictionary,s:float,u:float,span:Vector2)->float:
	var base:=super._batch_y(row,s,u,span)
	if row.id!=TARGET or u>=-_batch_half(row): return base
	var weight:=smoothstep(DRIVE.x-1., DRIVE.x, s)*(1.-smoothstep(DRIVE.y, DRIVE.y+1.,s))
	if weight<=0.: return base
	var out:=absf(u)-_batch_half(row)
	# Continuous flush gutter and a finite ramp to the unchanged outer macro
	# boundary. Opposite kerb and the full road crown are bit-identical.
	var gutter:=_batch_center(row,s).y-_n02_crown_at(_batch_half(row))
	var extent:=_batch_cut(row,-1.)-_batch_half(row)
	var edge:=macro_y(_batch_xz(row,s,-_batch_cut(row,-1.)))
	var depressed:=lerpf(gutter,edge,clampf(out/extent,0.,1.))
	return lerpf(base,depressed,weight)

var p74_native_cuts: Array = []
func _batch_build(row:Dictionary,span:Vector2)->Dictionary:
	var formed:=super._batch_build(row,span)
	if row.id==TARGET and not formed.is_empty(): p74_native_cuts=formed.cuts
	return formed
