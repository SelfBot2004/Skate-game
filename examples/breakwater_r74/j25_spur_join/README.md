# Held J25 to Reserve R401 Spur

Independent shared geometry fixture. Do not mount beside either J25 source
scene or separately mount ReserveR401Spur under it. This variant reconnects
the 7.081m survey-chainage gap from s352.919 to s360; the existing Spur
s360–366.25 is substituted, not counted again. The J25 inbound and R405 hard
chainages stay the same as the accepted inbound fixture.

The R401 centreline stays at surveyed x=-382 in the extension. A smooth blend
introduces the spur crown after world z235. The branch stays capped at the
old paired-throat location, and the broad works screen there deliberately still
closes onward R401 movement. A third physical screen protects the far spur end;
PC44, PC45 and PC46 remain untouched. This proves continuous asphalt under the
retained works screen, not a through-route or swept/stock/Android acceptance.

Regenerate: `/usr/bin/python3 tools/breakwater_qa/j25_spur_join_export.py --verify`.
Native: `godot --headless --path . --script res://tests/j25_spur_join_gate.gd`.
Exact plan: `/usr/bin/python3 tools/breakwater_qa/j25_spur_join_footprint.py examples/breakwater_r74/j25_spur_join/j25-spur-surface.json`.
