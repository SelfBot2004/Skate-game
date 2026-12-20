# N04 s81 nonuniform rim against the existing footway

Clip the three previously rejected expanded outlines at the projected native
hard-footway boundary and the surveyed face-export window. Split their
perimeters at source triangle edges and evaluate fixed directional grades on
each source triangle plane. Prefer the original footway height at shared
edges. These are necessary offline checks, not fresh native probes, interior
surface grades, or a proposed collision replacement.

All three candidates now leave exactly zero hard footprint overlap. Their
hard anchors are 1.120–1.141 m long, with maximum measured directional grade
0.181%, well below the unchanged 5.3% limit. The cut therefore need not
replace the protected footway. However, each rim still has about 0.966 m
of over-limit feather boundary and touches the face-extraction limit.
Each also includes 0.000003102 m² without projected native support. All
three are rejected before interior triangulation.

For the 5 mm candidate, approximately 0.364 m of feather face 8 rises
at 11.079% between (-79.951918, 222.167671) and
(-79.620687, 222.017899). This segment is inside the extraction window;
extending the window alone will not solve it. Target that segment and its
adjoining steep face 11 without moving the hard anchor. The southern
over-limit section crosses the extraction boundary at z220.90; capture
additional native faces before choosing a lock farther south. Keep the
original 10 gate and 12 external stop checks, and preserve the unsupported
sliver rather than inventing floor. No geometry, hold or mileage changed.

From repo root:
```sh
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_hard_rim.py |
  cmp - docs/breakwater-docks/qa/n04-va-y04-s81-hard-rim.json
/usr/bin/python3 tools/breakwater_qa/test_n04_va_y04_s81_hard_rim.py
```
