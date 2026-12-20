# J19: two remaining shallow-force failure locations

Read-only replay of the held J19 host with no geometry edits (pinned
Godot 4.8, fixed 60 Hz). East/south outward paths at the centre and
±15 mm ran with stock and with the disposable shallow-force diagnostic.
All 12 crossed; 30/30 original cap rays still hit. These are selected
failure-neighbourhood cases, not a comparable overall pass rate to
the earlier 18-case sweep.

- East outward centre: the extra solver slide is nearly down-facing
  (177.3° from up) and comes from the **same J19 pad carriageway** as
  the simultaneous legitimate upward floor contact. It begins about
  31 mm before the seam. It is not a new prop, side wall or barrier.
  Both adjacent 15 mm variants passed with the shallow-force trial.
- South outward centre: at 40.2 and 77.0 mm past the seam, the native
  ray still supports on E03MidJoinCarriageway face 5 while the rider
  gets zero slide contacts. Prior pad normal (-.00425,.99830,.05813)
  differs from the receiving normal (-.01004,.99995,-.00107). The
  first loss has +0.12694 m/s incoming world Y. The nearby −15 mm
  case also loses two ticks; +15 mm passes.

This points to contact/transition behavior, not an absent road tile.
Keep both failures held. Do not ignore downward collisions, restore
a stale grounded flag, or alter stock rider during this replay.

In a disposable imported checkout, run the existing
`e03_normal_probe_prepare.py` generator, then
`tools/breakwater_qa/j19_focus_prepare.py`. Run the generated
`tests/j19_three_arm_focus.gd` in Godot headless at fixed 60 Hz with
`E03_NORMAL_MODE=normal_load_shallow_witness`. Exit 1 is the expected
unmet strict gate. The sampled positions and native slides are in
`j19-focus-telemetry.json`. One generic ObjectDB cleanup warning
remains at shutdown; no decorative resource warning in this run.
