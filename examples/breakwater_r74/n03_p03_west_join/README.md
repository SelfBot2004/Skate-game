# N03 P03-side west join (capped QA)

Replaces two isolated N03 blocks (s277.75–286.75 and s289.50–296.50)
with a single road from s277.75–296.50. Only s286.75–289.50 is new
(2.75 m). The original outer physical barriers remain; only the
former internal pair is retired in this opt-in fixture. It does not
join the separate upper P03 span at s299.25–309.25.

The existing full 7.30 m carriageway has a C² transverse transition
between s280 and s294 with the original far approaches unchanged.
The narrow maintenance edge blends to the original compact outside
finish; there is no new pedestrian route. The protected PC22/PC25
crossings and nearby K3/P03 reservations are not opened or moved.

    godot --headless --path . --script res://tests/n03_p03_west_join_polygon_export.gd > /tmp/n03-p03-polys.log
    /usr/bin/python3 tools/breakwater_qa/n03_p03_west_join_footprint.py /tmp/n03-p03-polys.log
    godot --headless --path . --script res://tests/n03_p03_west_join_native_gate.gd
    godot --headless --path . --script res://tests/breakwater_r74_road_batch_holds_gate.gd -- res://examples/breakwater_r74/n03_p03_west_join/N03P03WestJoinQA.tscn

Keep this separate from the native default scene, and don't count the
already constructed 16 m twice. No traffic or release approval.

The narrowing intentionally returns two exact former interior
feather/tie-in witnesses to their original macro datum. The exact CAD
audit proves both are inside the retired edge footprint, outside the
new road and clear of every protected footprint. The native gate
permits only those two named old owners to transition to the macro
owner and verifies their heights and clearance from both exact
outside barriers; every other protected sample is unchanged.

Do not use this as a stock-rider acceptance result. The unchanged
controller ran four cases with both physical old-end contacts and zero
wheel-ray misses, but six transient floor-state flags in the lower
direction. Generic guard-name matching also expects the joined row ID,
while this fixture deliberately retains the original panel identities.
