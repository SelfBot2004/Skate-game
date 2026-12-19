extends "res://tests/n06_reprofile_terrain_gate.gd"
const SPANS:="res://examples/breakwater_r74/n03_compact_batch/spans.json"
func baseline_scene()->String:
	return "res://examples/breakwater_r74/n06_reprofile/BreakwaterN06ReprofileQA.tscn"
func candidate_scene()->String:
	return "res://examples/breakwater_r74/n03_compact_batch/N03CompactApproachesQA.tscn"
func retained_span_ids()->Dictionary:
	var rows:=super.retained_span_ids()
	rows.merge(_read_manifest_files(PackedStringArray(["res://examples/breakwater_r74/n06_reprofile/n06_reprofile.json"])))
	return rows
func test_manifest_paths()->PackedStringArray:
	return PackedStringArray([SPANS])
