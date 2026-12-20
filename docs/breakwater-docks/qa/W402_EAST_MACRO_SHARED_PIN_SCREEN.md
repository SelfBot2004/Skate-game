# W402 shared native XZ pin feasibility (V5 plan only)

Exact rational intersection of the V3 cutter rim against 298 actual
pre-east original polygon edges finds 17 strict crossings. No crossing
is already binary32 exact. Three admit a nearby binary32 point that
lies on its exact old source edge; 14 do not admit such a point in
the inspected ±13 ULP neighborhood. The useful outside atlas diagonal
pin is [−371.2181396484375, 141.2181396484375], exactly on its
old native plane boundary, not the previous off-diagonal float32 pin.
This does not install or certify a continuous macro owner.

## Next cut geometry

For the 14 blocked crossings, do not round the two owners
independently or just increase the snap radius. Reuse the exact actual
protected pavement rim and original gate footprints. Keep untouched
source polygons literal and build one unified common local partition:
retriangulate through a common exact edge fan for coplanar old polygon
neighbors, or where a true source break cannot accept a local shared
pin, author the smallest explicit permitted change to the new mouth
radiating connector edge. Both owners must share that representable
edge in the final intended footprint. Process each original source
plane once against the same union. Verify exact projected old and new
coverage/ownership, existing 5.3% grade and fan-area cutoff, named
original failed-pose ray plus its 156 native collars and sole new mouth
support, then still keep every old and temporary exterior guard
physical. No route or stock run from this screen.

Replay the rational screen using the decoded original macro capture
and the same V3 mouth payload:

```sh
/usr/bin/python3 -B tools/breakwater_qa/w402_east_macro_shared_pin_screen.py \
  /tmp/w402-original-macro.json /tmp/w402-east-v3.json |
  cmp - docs/breakwater-docks/qa/w402-east-macro-shared-pin-screen.json
```
