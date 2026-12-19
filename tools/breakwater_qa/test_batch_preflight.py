import unittest
from batch_preflight import allowed, evidence_issues, resource_issues, scene_issues


class PreflightTests(unittest.TestCase):
    def test_filters_default_game_and_editor_sidecars(self):
        self.assertFalse(allowed("game.tscn"))
        self.assertFalse(allowed("project.godot"))
        self.assertFalse(allowed("tests/fixture.gd.uid"))
        self.assertFalse(allowed("docs/breakwater-docks/qa/.scratch"))
        self.assertTrue(allowed("tests/fixture.gd"))
        self.assertTrue(allowed("BREAKWATER_HANDOFF.md"))

    def test_scene_requires_indexed_not_untracked_dep(self):
        src='[ext_resource type="Script" path="res://tests/native.gd" id="1"]'
        self.assertEqual([],scene_issues("preview.tscn",src,{"tests/native.gd"}))
        self.assertEqual(["preview.tscn: not in Git index: res://tests/native.gd"],
                         scene_issues("preview.tscn",src,set()))


    def test_godot_script_literal_preload_requires_tracked_clean_file(self):
        src = """# preload("res://tests/retired.gd")
const Probe = preload(
    'res://tests/native.gd'
)
func _ready():
    load("res://tests/optional.gd")
"""
        self.assertEqual([], resource_issues("tests/entry.gd", src, {"tests/native.gd"}))
        self.assertEqual(
            ["tests/entry.gd: working copy differs from screened dependency: res://tests/native.gd"],
            resource_issues("tests/entry.gd", src, {"tests/native.gd"}, {"tests/native.gd"}))
        self.assertEqual(
            ["tests/entry.gd: not in Git index: res://tests/native.gd"],
            resource_issues("tests/entry.gd", src, set()))

    def test_text_resource_requires_indexed_dependency(self):
        src = '[ext_resource type="Shader" path="res://art/road.gdshader" id="1"]'
        self.assertEqual(
            ["tests/surface.tres: not in Git index: res://art/road.gdshader"],
            resource_issues("tests/surface.tres", src, set()))

    def test_working_copy_cannot_supply_other_ledger_evidence(self):
        foo="docs/breakwater-docks/qa/footway-pass-summary.json"
        bar="examples/breakwater_r74/road_batch/north_service_phase2.json"
        rogue="tools/breakwater_qa/road_completion_inventory.py"
        events=evidence_issues({foo,bar,rogue},{foo,bar},{bar,"tests/native.gd.uid"})
        self.assertEqual([
            "untracked ledger input (not in screened revision): "+rogue,
            "ledger input differs from screened revision: "+bar,
        ],events)


if __name__=="__main__":
    unittest.main()
