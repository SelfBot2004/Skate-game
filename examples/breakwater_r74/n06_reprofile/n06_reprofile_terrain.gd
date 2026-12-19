extends "res://examples/breakwater_r74/road_batch/multi_road_batch_terrain.gd"
## Closed full-width service-road fit within the narrow K3-12 / K3-16 seam.
## Existing surveys and the base roadway are unmodified. Only a named QA row
## uses a transverse correction on this straight portion.
const N06_REPROFILE_FILE := "res://examples/breakwater_r74/n06_reprofile/n06_reprofile.json"
const HARD_SPANS := {
	"N06CompactParallelService": Vector2(148.75,163.50),
	"N06CompactEastOfLamp": Vector2(168.75,176.75),
}
const OFFSET_M := -.75
const EDGE_ADD_M := .54

func _batch_sources() -> PackedStringArray:
	var sources := super._batch_sources().duplicate()
	if not sources.has(N06_REPROFILE_FILE): sources.append(N06_REPROFILE_FILE)
	return sources

func _batch_center(row: Dictionary,s: float) -> Vector3:
	var c := super._batch_center(row,s)
	if not HARD_SPANS.has(row.id): return c
	var along := super._batch_center(row,s+.12)-super._batch_center(row,s-.12)
	var axis := Vector2(-along.z,along.x).normalized()
	return c+Vector3(axis.x,0.,axis.y)*OFFSET_M

func _batch_build(row: Dictionary,span: Vector2) -> Dictionary:
	if HARD_SPANS.has(row.id):
		if row.road!="N06" or span!=HARD_SPANS[row.id] or not is_equal_approx(float(row.width_m),7.) or row.section!="maintenance":
			return {}
		if not is_equal_approx(float(row.get("survey_offset_m",0.)),OFFSET_M) or not is_equal_approx(float(row.get("compact_formation_extra_m",0.)),EDGE_ADD_M):
			return {}
		# Keep 7m of carriageway. Protected existing skate ribbons provide
		# separation; the 18cm outside edge is a service strip, not a walk.
		# 160mm kerb + 180mm apron + 200mm blend = 540mm each side.
		row["left_cut_m"]=float(row.width_m)*.5+EDGE_ADD_M
		row["right_cut_m"]=row.left_cut_m
	return super._batch_build(row,span)
