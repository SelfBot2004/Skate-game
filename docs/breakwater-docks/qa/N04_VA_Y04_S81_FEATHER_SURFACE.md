# N04 s81: local two-facet feather patch

The final two problematic rim segments can now be included in an explicit
two-triangle, single-owner plan. For each segment, its along-edge slope fixes
one component of the plane gradient. The 5.3% norm cap then gives a closed
interval of valid heights at the actual inboard fan vertex. Intersecting the
two intervals and using their midpoint gives a +4.059 mm inboard change and
a worst **5.0% full 2D grade** (not an edge-only test). Leaving the authored
inboard height would lie below the intersected interval.

The exact OGR footprint consists of 0.00101236 m² of registered macro and
0.00006019 m² of registered feather. Neither the retained footway nor the
unassigned sliver is touched at the published 2e-7 m² tolerance. This is a
local geometry constraint, not approval of the whole walk connection.
The two moved rim pins must become internal to a larger, native-source cut.
Its exterior must retain the original heights, plus the floor, gate and
holds. Extend the same gradient solver to all perimeter and neighbouring
facets and replay the native grade, retained-owner and 72 seam-pair gates
before using the patch. No scene, native collision, holds or mileage changed.

Replay from repository root:

```sh
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_feather_surface.py \
 | cmp - docs/breakwater-docks/qa/n04-va-y04-s81-feather-surface.json
```
