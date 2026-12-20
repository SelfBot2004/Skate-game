# South Arrival building-ID and staff-only fixtures

The engineering stores and maintenance workshop stay locked. This
opt-in module adds two hooded wall lights on the high B07 maintenance
jambs, and small flush staff-only building-ID plates on B07 and B08.
There are no arrows, entrance cues, extra ground props or fake links
through the adjacent closed paths. The B07 lamp model is visual only;
there are no active lights or new collision bodies. The plates project
24 mm; the lamps project 305 mm at 3.35 m above B07's threshold
with their lower geometry still above that mark.

Both lamps reuse the user-supplied Pack 06 **Flood Lights** by James
Ray Cock / Poly Haven (CC0 1.0). The existing reviewed
[asset credits](../../../art/bd04/premade_shared/Pack06WallFlood-CREDITS.md)
describe the GLB's source, derivative and checksum. No binary, new
download, attribution substitution or procedural scatter was added.

Mount `SouthArrivalDressing.tscn` at identity next to the existing
`R71Architecture` child. The module checks the real door and named
jamb owners before placing anything; the default or playable scene
is not changed. `SouthArrivalFacadeQA.tscn` mounts the original
compact architecture scene and the same opt-in module. Neither fixture
opens a cap or represents a whole-dockyard terrain or Android test.

Run after importing the existing assets:

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 \
 -s tests/south_arrival_facade_gate.gd
```

Verified on 794ee402c65b50292f8c1c1a8f17b19c0a075639, Godot
4.8.6b1d9928d, in a compact selected-asset checkout: four fittings,
36 native wall contact rays with zero mount error, two original
door owners retained, and 270 existing native facade box bodies
unchanged in transform, layer and dimensions. No new collision or
runtime light nodes. This did not test visibility/performance
within a full district or on a phone.
