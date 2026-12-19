# N03 compact approach bundle, opt-in closed QA only

This fixture places three independent planned N03 approaches without
joining them to other road sections. Each retains the full 7.30 m
carriageway, plus a narrow kerb / maintenance edge and feather. It does
not add footways, open any junction, crossing or live route, or change
the default map.

- P03 approach: s289.50–296.50, offset +1.50 m on the native axis.
- Parallel N12 approach: s386.75–394.25, offset +2.00 m.
- Ship-out approach: s531.00–539.50, offset −1.00 m.

The shorter approach bounds are deliberate. The longer s247–277.75
gap encounters K3-23/K5-12/K3-22 and PC22/PC25. The s309.25–348 gap
contains the J09/PC23/N12 complex; the remainder of s384–429 needs
coordinated J08/N12 treatment. The southern edge keeps PC31, Y06 and
the K3-25 ribbon intact. Do not use the raw gap accounting as a reason
to pave these reservations.

    godot --headless --path . --script res://tests/n03_compact_approaches_polygon_export.gd > /tmp/n03-compact-polys.log
    /usr/bin/python3 tools/breakwater_qa/n03_compact_approaches_plan.py --godot-log /tmp/n03-compact-polys.log
    godot --headless --path . --script res://tests/n03_compact_approaches_gate.gd
    godot --headless --path . --script res://tests/breakwater_r74_road_batch_holds_gate.gd -- res://examples/breakwater_r74/n03_compact_batch/N03CompactApproachesQA.tscn

Source-only native QA. The two shortest spans are below the standard
8 m independent stock approach minimum. No mobile or traffic approval
is inferred.

Reference native evidence: 14,527 strict geometry checks, 1,317 exact
unchanged inherited collision records and 12,862 protected substrate
columns. All 90 total physical end panels passed 4,680 bilateral rays
and 1,980 swept capsule stops in the combined fixture. Of those panels,
six are the new paired N03 closures. Only these three disjoint hard
chainage lengths count as new.
