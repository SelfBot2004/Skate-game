# N04 s81 centre with whole original hard pins

Replace the sampled middle-side pins with only the actual binary32
vertices of the original hard-footway boundary. Retain the four exact
transverse endpoints shared with the earlier lower and upper drafts.
OGR + SciPy gives 456 vertices and 896 positive-area draft triangles,
covering 1.530712190 m². Peak exact 2D grade 3.895637%, float32 3.895635%;
zero packed degenerates or cap overlap.

OGR gives an apparent 3.55e-15 m² overlap with the hard walk. The
independent exact-rational probe clips the actual binary32 triangles
against all 22 hard and 16 cap source faces. 28 hard-face bounding-box
candidate pairs have **exactly zero** rational positive intersection area;
there are no cap candidate pairs. The former 1.278e-7 m² overlap in the
sampled combined trial is not rounded away; this is a distinct geometry.

The underlying 3.101815e-6 m² original central support sliver is still
reported rather than omitted. This new middle was not yet substituted
into the compact combined Godot check. It does not repair the separate
lower-corner macro perimeter gap or grant permission to mount or release.

```sh
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_strict_middle.py |
  cmp - docs/breakwater-docks/qa/n04-va-y04-s81-strict-middle.json
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_strict_middle_exact.py |
  cmp - docs/breakwater-docks/qa/n04-va-y04-s81-strict-middle-exact.json
```
