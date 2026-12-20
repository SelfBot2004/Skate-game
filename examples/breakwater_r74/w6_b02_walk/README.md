# W6-B02 administration approach

This opt-in review fixture retains the N08 native district host and all
80 original road caps. It adds two separately capped W6-B02 pieces:
the original north–south leg (18 m) and the original diagonal leg
(22 m). Both have a 2 m clear jointed concrete deck and a 0.16 m native
kerb on each side. Nothing is graded through the port administration door,
the elbow between the pieces, N05, J12 or PC48.

OGR/GDAL uses the authored W6-B02 coordinates, including the leading
1.216508646 m connector when calculating plan chainage. The intervals
are 10.466508646–28.466508646 m and 49.466508646–71.466508646 m. The full
kerb footprints screen against 902 reservations. The screened minimum
clearance is 0.450 m to an unrelated reserve, 0.521422 m to J12,
0.648 m to PC48 and 5.431916 m to N05. Both untrimmed controls intersect
the protected N05/J12/PC48 area and are not built.

The native check snapshots original cap footprints and exterior/approach
rays before mounting the pavement, then checks both pieces, with barrier
probes in both directions. It does not test connected traversal or approve
an opening, rider behavior, rendered quality or Android performance.

Run from an imported project with pinned Godot 4.8.6b1d9928d:

```sh
/usr/bin/python3 tools/breakwater_qa/w6_b02_walk_screen.py --verify
godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/w6_b02_walk_gate.gd
```
