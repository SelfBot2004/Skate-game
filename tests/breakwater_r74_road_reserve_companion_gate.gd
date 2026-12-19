extends "res://tests/breakwater_r74_road_batch_followup_gate.gd"
## Counts only three later companion strips; keeps first and follow-up roads.
func baseline_scene() -> String:
	return "res://examples/breakwater_r74/road_batch_followup/BreakwaterRoadBatchFollowupQA.tscn"

func candidate_scene() -> String:
	return "res://examples/breakwater_r74/road_batch_followup/BreakwaterRoadReserveCompanionQA.tscn"

func retained_span_ids() -> Dictionary:
	var paths:=_first_paths()
	paths.append_array(super.test_manifest_paths())
	return _read_manifest_files(paths)

func test_manifest_paths() -> PackedStringArray:
	return PackedStringArray(["res://examples/breakwater_r74/road_batch_followup/reserve_spans.json"])
