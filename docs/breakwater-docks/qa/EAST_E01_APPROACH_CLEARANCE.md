# E01 Customs–Quay footway on the east playtest host

The positive-offset 1.8 m footway is measured on the actual
`EastClosedRoadLinksQA.tscn` host, not merely on the earlier isolated
E01 scene. The sampling runs from E01 s98 to s168 (0.20 m intervals),
including the two former join interfaces. Five transverse offsets
sample the intended footway and search for a second support. Three
offsets also check a standing 1.85 m high, 0.60 m diameter capsule,
25 mm above native support. The source bounds are not widened or
pushed into a nearby setback or protected reservation.

Approach work stops are retained and verified with opposed rays.
This is intentionally an instrumented footway envelope and not a
claim of rider passage, an opened crossing or access, or a certified
walk-up to the full untested endpoints. No game, lighting or assets
were modified.

```sh
godot --headless --disable-render-loop --fixed-fps 60 --script tests/east_e01_walk_clearance_gate.gd
```
