extends "res://examples/breakwater_r74/road_batch/multi_road_batch_terrain.gd"
## Separately capped freight driveway trial; no crossing or P06 access change.
const R404_SLICE_ID := "R404FreightOffsetApproach"
const R404_SLICE_INPUT := "res://examples/breakwater_r74/r404_freight_approach/spans.json"
# Constant translation perpendicular to the surveyed final straight. No width
# reduction, station compression or local change to the surveyed road grade.
const R404_SLICE_SHIFT := Vector3(1.46878, 0., 0.85654)
var freight_approach_cuts: Array = []

func _batch_sources() -> PackedStringArray:
	var paths := super._batch_sources()
	paths.append(R404_SLICE_INPUT)
	return paths

func _batch_center(row: Dictionary,s: float) -> Vector3:
	var c := super._batch_center(row,s)
	return c + R404_SLICE_SHIFT if row.id == R404_SLICE_ID else c

func _batch_build(row: Dictionary,span: Vector2) -> Dictionary:
	var result := super._batch_build(row,span)
	if row.id == R404_SLICE_ID and not result.is_empty():
		freight_approach_cuts = result.cuts
	return result
