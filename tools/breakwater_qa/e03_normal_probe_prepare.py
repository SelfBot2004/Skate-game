"""Generate disposable diagnostic rider variants in an isolated SkateLab checkout."""
from pathlib import Path

tests = Path("tests/diagnostics")
stock = Path("scripts/rider.gd").read_text()
assert stock.count("\tmove_and_slide()")==1
candidate = stock.replace("class_name SkateRider\n","").replace("\tmove_and_slide()", '''
	if grounded and not popped and incoming.dot(up_direction)>0.0 and (OS.get_environment("E03_NORMAL_MODE")!="normal_load_shallow_witness" or prior_normal.dot(up_direction)>cos(atan(.035))):
		velocity += (Vector3.DOWN * G).project(prior_normal) * delta
		if OS.get_environment("E03_NORMAL_MODE") in ["normal_load_min_snap_margin","normal_load_shallow_witness"]:
			floor_snap_length=0.0
	move_and_slide()'''.lstrip("\n"),1)
(tests/"e03_normal_load_candidate.gd").write_text(candidate)
source=(tests/"e03_synthetic_support_ab.gd").read_text()
(tests/"e03_load_synthetic.gd").write_text(source.replace("res://scripts/rider.gd","res://tests/diagnostics/e03_normal_load_candidate.gd"))
release=(tests/"e03_stock_release_controls.gd").read_text()
(tests/"e03_load_release.gd").write_text(release.replace("e03_synthetic_support_ab.gd","e03_load_synthetic.gd"))
