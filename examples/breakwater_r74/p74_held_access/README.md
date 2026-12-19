# Held R401 / P74-D staff-court access

Run `P74HeldAccessQA.tscn` as an independent test scene. It hosts the existing reserve-road companion and adds the surveyed R401 carriageway at 73.50–86.25 m only. It does not connect either traffic end, admit traffic/skaters to the court, touch the playable dockyard, or claim final driveway or highway compliance.

The 7.30 m carriageway and its crown are unchanged in section; west retains the raised kerb. Service edges are not called footways. The court-facing edge uses a nominal 5.50 m flush band with 1.0 m runouts aligned to the existing 5 m P74-D mouth. Its apron ties back to unmodified terrain at the standard formation edge. A separately rooted works screen crosses only the nominal court-entry throat; two existing-form road screens retain both chainage holds. No external court regrade, drains, lighting changes, or swept-path release is included.

One-world native test/export:

`P74_SHAPES=/tmp/p74-exact.json godot --headless --path . --script res://tests/p74_held_access_gate.gd`

Plan exact-footprint verification:

`/usr/bin/python3 tools/breakwater_qa/p74_held_access_footprint.py /tmp/p74-exact.json`
