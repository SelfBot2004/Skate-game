# N04 west footway around L-N04-03 (closed design preflight)

A surveyed-width pedestrian detour from actual N04 s62 to s81. The 1.80 m
usable strip leaves the older west footway before the gate and bypasses the
lamp on its west side. It crosses the existing VA-Y04 stub at right angles on
a 1.80 × 6.00 m **flush** shared-surface marking envelope, not a raised speed
table, kerb, obstruction or second collider. The 6 m gate route stays held
and unaltered. The existing VA asphalt supplies all crossing support.

The north and south ramp proposals connect both old footway edge vertices
at each terminal and the native clipped asphalt at each driveway edge.
There is zero new footprint over either original N04 asphalt piece. The
conservative construction allowance is 120 mm outside the usable strip
and does not take any space inside the 6 m driveway.

This is a plan with detached native source witnesses, not a new runtime
pavement. Integration must trim only the overlapping west kerb/verge
supports between the given native terminals and keep one terrain owner.
Do not overlay another collider on the retained gate approach, credit road
metres, or open the gate. Drainage, physical markings, accessibility and
swept paths have not been approved.

## Reproduce

After importing assets:

```sh
godot --headless --path . --disable-render-loop -s tests/n04_va_y04_walk_witnesses.gd \
  | sed -n 's/^N04_NATIVE_WALK_PORTALS //p' \
  > examples/breakwater_r74/n04_va_y04_walk/native-portals.json
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_walk.py
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_walk.py --verify
```

The proof derives the matched source heights from actual N04 native mesh
edges and VA-Y04 clipped native triangles. It measures the entire usable
strip and conservative construction envelope against 850 protected features;
longitudinal, transverse and individual triangle slopes are checked separately.
