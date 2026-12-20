# N04 lower macro rim: exact T-junction gap

The raw native triangles 18 and 19 use macro edges A→T and T→B,
while face 20 uses a single edge B→A. All three endpoints are recorded
verbatim. In packed XZ, T is 5.034 µm off the line AB. Its loaded Y is
only 3.330 nm above face 20's surface at that point. The full triangular
projection between the edges has exact rational area 99839/8589934592 m²
and terminates at shared original vertices A and B.

Only 6.017281e-7 m² is confirmed as unsupported inside the verified capture
window. Another 1.102106e-5 m² extends outside that window; the full face
vertices describe the band but do not prove no other owner or protected
reserve in the far part. At packed x=-80.650001525879, the gap is 0.999616 µm
wide and neither nearest bounding float32 z lies strictly inside it.
A native ray missing this gap would not prove it closed.

Do not move the rim by a small X offset or add a second support strip.
A future candidate should use a shared same-owner polyline at this old
macro T-junction while preserving existing exterior controls, only after
capturing the required region and its ownership. No mesh, cap, gate,
route or mileage changed.

```sh
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_lower_gap.py |
  cmp - docs/breakwater-docks/qa/n04-va-y04-s81-lower-gap.json
```
