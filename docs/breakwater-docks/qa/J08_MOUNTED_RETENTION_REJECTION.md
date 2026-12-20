# J08 native single-owner road: exact retention failed

The isolated full-scene trial actually loaded the original approach and the
s386.75–398.25 single-owner replacement on pinned Godot
4.8.stable.official.6b1d9928d, under separate scene roots. The native
generator rejected no road spans. All **90** original caps had identical
positions, rotations, and shape extents. The original J08 s394.09 panel
and added outside panel blocked **84** bidirectional rays between them.
All 304 interior ray samples had support, at most **0.004054 mm** off
the intended surface height.

The first test exited 1. Its initial owner guard used the name of the
nested Collision body instead of its carriageway parent. Its exterior
comparator also included the differing test scene root names. The
[reported comparison](j08-mounted-retention-rejection.json) strips only
those root names and preserves the full ray data otherwise. It still
finds **34 of 98 protected probes changed**: no owner changed and no
floor disappeared, but heights changed by up to **0.010491 mm** and
normal vectors by up to **0.000041723**. This fails the unchanged exact
retention gate, independent of the checker name fix. In particular the
largest height difference is the old left feather at s394.20/u−4.10.
The compact generator's usual downstream resampling must not replace
retained upstream road/terrain faces; the next trial should reuse those
old native triangles and rebuild only the new join/cut region.

[Emitted cut geometry](j08-mounted-footprint.json) passed all seven OGR
checks. The actual shared feather is 1.263356 m² with zero projected
overlap inside new hard asphalt and retains at least .445442 m to the
conservative current N12 formation across the entire native cut. The
shared geometry is serialized separately from the exclusive N03 piece;
it does not authorize a second collision owner over the same area.

The historical scene, normal road network, and player stay
unchanged. This fixture is a reproducible rejection, not installed or
credited road and not stock rider/Android evidence.

Reproduce with the adjacent patch in a disposable clean checkout at
`c95e670ddf65d1da4f12a5c9c29f1466807df258`. It is not applied by default.

```sh
git apply --check docs/breakwater-docks/qa/j08-mounted-retention-reproducer.patch
git apply docs/breakwater-docks/qa/j08-mounted-retention-reproducer.patch
timeout 600 godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/j08_one_owner_mounted.gd
```
