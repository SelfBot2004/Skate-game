# R401 south freight approach: street finish

Open `BreakwaterR401StreetDetailsQA.tscn` directly. This preview inherits
the existing capped R401 SouthDual asphalt and two walks at s13.25–38.75.
It adds three 100mm-wide 1008 candidate dashes at s18–20, 24–26 and 30–32,
following the smoothed native surveyed center and crown, and one bounded
run of five shallow expansion joints and eight separate kerb block seams
on the positive-offset walk. The two candidates nearest the caps are
excluded, not clipped. No colors indicate a legal crossing or lane change.

The subtle worn thermoplastic follows the road in mesh geometry. The
walk and kerb details are flush render-only surfaces; there are no new
collision shapes, raised obstacles, structures, dropped kerbs or opened
approaches. It does not change road or pedestrian coverage, traffic control,
sightline approvals, physics, performance tuning or the Android release.

Tests (from repository root after Godot import):

```sh
/usr/bin/python3 tools/breakwater_qa/r401_street_details_plan.py --verify
godot --headless --path . --script tests/r401_street_details_kernel.gd
godot --headless --path . --script tests/r401_street_details_gate.gd
```
