# E02 western footway on the active east host

The native continuity gate uses `EastClosedRoadLinksQA.tscn` and the
same retained 21.00 m E02 road between s10 and s31. Its western 1.80 m
raised footway is tested at five cross-section offsets over s10.80–30.20,
including the two linked interfaces. Three offsets additionally check a
standing 1.85 m by 0.60 m capsule with 25 mm ground clearance; isolated
point probes verify actual kerb face ownership and upstand. The outside
0.80 m at either end is not sold as usable walk-through: the physics
check instead intercepts four walking-side rays in both directions at
each existing outer barrier.

No pavement, grades, game objects, navigation, openings, or rider
settings are altered. This is an instrumented pedestrian envelope,
not a gameplay, accessibility or public-traffic approval.

```sh
godot --headless --disable-render-loop --fixed-fps 60 --script tests/east_e02_walk_clearance_gate.gd
```
