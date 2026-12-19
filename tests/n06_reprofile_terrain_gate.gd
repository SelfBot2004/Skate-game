extends "res://tests/breakwater_r74_heavy_road_batch_gate.gd"
## Existing all-road witness plus exact repeated controls on both retained paths.
func baseline_scene() -> String:
	return "res://examples/breakwater_r74/road_batch_followup/BreakwaterRoadBatchFollowupQA.tscn"

func candidate_scene() -> String:
	return "res://examples/breakwater_r74/n06_reprofile/BreakwaterN06ReprofileQA.tscn"

func retained_span_ids() -> Dictionary:
	var paths:=_first_paths()
	paths.append("res://examples/breakwater_r74/road_batch/north_service_phase2.json")
	paths.append("res://examples/breakwater_r74/road_batch_followup/east_spans.json")
	return _read_manifest_files(paths)

func test_manifest_paths() -> PackedStringArray:
	return PackedStringArray(["res://examples/breakwater_r74/n06_reprofile/n06_reprofile.json"])

func probes() -> Dictionary:
	var all:=super.probes()
	var skate:=PackedVector2Array()
	# The pilot is on the exact straight parallel segment. Measure a dense
	# comb across both adjacent planned ribbons, including their inner edges.
	for i in range(65):
		var x: float=lerpf(-186.,-154.,float(i)/64.)
		for dz: float in [-1.74,-1.,0.,1.,1.74]:
			skate.append(Vector2(x,125.+dz))
			skate.append(Vector2(x,137.50+dz))
	all["N06RetainedParallelSkateRibbons"]=skate
	return all
