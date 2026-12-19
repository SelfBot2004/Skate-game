extends "res://tests/breakwater_r74_heavy_road_batch_gate.gd"
## Proves only second-pass lengths; first batch collider transforms/digests
## and non-formation floor columns must match its separately published scene.
func baseline_scene() -> String:
	return "res://examples/breakwater_r74/road_batch/BreakwaterR74HeavyRoadBatchQA.tscn"

func candidate_scene() -> String:
	return "res://examples/breakwater_r74/road_batch_followup/BreakwaterRoadBatchFollowupQA.tscn"

func retained_span_ids() -> Dictionary:
	return _read_manifest_files(_first_paths())

func test_manifest_paths() -> PackedStringArray:
	return PackedStringArray([
		"res://examples/breakwater_r74/road_batch/north_service_phase2.json",
		"res://examples/breakwater_r74/road_batch_followup/east_spans.json",
	])
