# N04 s81: clip the trial back from the old feather

The two final native feather witnesses rise at **6.134%** along their own
edge. A different triangulation cannot make that pair pass the existing
5.3% cap. Retain the original feather, old walk, gate and road holds.

GDAL intersects the surveyed rows 12–16 strip with the exact published
native owner-cell polygons, holding the same 80% of the 1.8 m plan width.
A **50 mm** keep-out to the feather stops the trial at fractional row
**15.454**, or **178 mm** short of its old right-hand endpoint. This leaves
**1.600 m²** on macro, a **1.116 m** run measured along the left edge, and
**516 mm** to the old walk. The three keep-outs bracket the reduction.
All output areas are clipped back to the old macro owner; the uncut
floating-point spill of 0.000000022 m² is reported separately, not treated
as support.

This is a boundary for a later transition, **not** a connection, walk
grade, finished section, or new credit. Do not mount another unchanged
partial coupon. Before investing in an installed bypass, demonstrate a
new continuation around or through a separately guarded feather regrade,
then test the whole transition against actual native faces, the 5.3%
grade criterion, 0.35 mm seam limit and all retained stops.

Re-run from the repository root:

```sh
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_feather_bypass.py \
  | cmp - docs/breakwater-docks/qa/n04-va-y04-s81-feather-bypass.json
```
