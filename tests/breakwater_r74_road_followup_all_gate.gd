extends "res://tests/breakwater_r74_road_batch_followup_gate.gd"
## Proves all follow-up strips together against the unmodified first batch.
func candidate_scene() -> String:
	return "res://examples/breakwater_r74/road_batch_followup/BreakwaterRoadReserveCompanionQA.tscn"

func test_manifest_paths() -> PackedStringArray:
	var paths:=super.test_manifest_paths()
	paths.append("res://examples/breakwater_r74/road_batch_followup/reserve_spans.json")
	return paths
