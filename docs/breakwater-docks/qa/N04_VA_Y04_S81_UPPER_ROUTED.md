# N04 s81 upper return: routed-lock screen

Use the 47 macro, 22 feather, 22 protected footway and 16 original
tie-in cap faces from the widened native export. In z222.65–223.15,
the search evaluates 4,851 exact piecewise source-plane edges of an
outward-only layered graph (25 mm z samples). No checked edge needed
a protected floor/cap overlap or missing-source allowance.

The best route, allowed to reverse z, peaks at 3.529% when measured
along its zigzag, but two fixed rim points only 20.335 mm apart have
3.461 mm rise. Their straight chord lies inside the footprint, so a
continuous replacement deck would require at least 17.019% gradient
there. The zigzag does not solve the 5.3% 2D gate. Restricting the same
graph to either monotonic z direction fails even the edge test
(8.675% increasing z; 8.416% decreasing z). These are bounded sampled
results, not a proof that smarter curves can never work. The reported
zigzag outline also has a tiny 2.41e-9 m² hard-edge overlap, not approved.

Four obstructing native feather faces still cross the upper capture boundary
z223.15: faces 18–21 have 15.16–17.07% plane gradients. Fronts 20/21 extend
to z223.659943 even among the faces gathered by the narrower extractor.
The follow-up read-only selector at x[-81.10,-79.15], z[222.40,224.40]
was mounted on bef2b0ec. Godot passed 247 assertions with 220 old perimeter
hits, all 10 locked-gate and 12 outside-panel hits, and zero failures. The
new selector exported 13 macro, 10 feather and 10 hard footway triangles;
no tie-in cap triangle intersects this window. The four new high-z feather
triangles are still 17.066–17.145%, extending to z224.659088 among the
selected whole faces. Do not extend a fitted plane past its exact source
triangle or infer that all surfaces just beyond the window were captured.
The two export/write checks are in the native log's 247 count; the raw
JSON records the 245 checks collected before writing.

No terrain, original hard walk, cap, gate, release or mileage changed.

```sh
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_upper_routed.py |
  cmp - docs/breakwater-docks/qa/n04-va-y04-s81-upper-routed.json
N04_VA_MOUNTED_EXPORT=/tmp/n04-upper-return-native.json godot --headless \
  --path . --disable-render-loop --fixed-fps 60 \
  -s tests/n04_va_y04_s81_upper_return_source.gd
```
