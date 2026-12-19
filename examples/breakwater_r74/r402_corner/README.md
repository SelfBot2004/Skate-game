# R402 closed eased-corner scene

The surveyed bend near s35 folds a full-width offset ribbon over itself. This separate Godot scene produces one continuous 7m carriageway and two 1.8m walks at surveyed hard chainage s19.25–44.75. The existing lower and upper spans' end chainages are retained. Existing internal screens near s32.75 and 40.25 are not duplicated inside the isolated fixture and the two outer stops remain. The repository's original split companion scene remains independently available.

The local s29–43 centerline bend uses a cubic with the exact untouched portal positions and tangents, retaining the surveyed level by chainage. This re-engineers both immediate approaches around the kink; s32.75–40.25 only (7.50m of survey chainage, approximately 6.42m along the eased geometry) is new road extent. The lower stop is widened with its full cross-section; no unrelated shield is moved. The footprint verifies PC36, PC40, J22, existing protected paths and all other mapped reservations. No route, crossing, turning or Android/stock-rider release follows from this gate.

`R402_SHAPES=/tmp/r402-corner.json godot --headless --path . --script res://tests/r402_corner_gate.gd`

`/usr/bin/python3 tools/breakwater_qa/r402_corner_footprint.py /tmp/r402-corner.json`
