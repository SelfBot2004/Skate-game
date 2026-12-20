# N04 s81 north pocket and southern capture preparation

Absorb only native right-feather faces 8/11, then try 8/10/11, with
four clearance margins. Keep the surveyed hard footway and native
footprint ownership, using the original 10 gate and 12 exterior
stop checks as protected baseline evidence. No Godot collision edited.

All eight offline outlines are rejected. Absorbing 8/11 removes the
original over-grade face 8 from the perimeter, but moves much of the
northern lock onto face 10 (up to 15.08%). Including face 10 reduces
the northern over-limit boundary to about 0.282 m, but exposes faces
12/13 on buffered cases, with a maximum 17.03%. All alternatives
preserve zero hard footprint overlap but retain the old unsupported
sliver and about 0.588 m of southern over-limit boundary. This
rules out a north-only whole-face pocket as a complete fix.

The new read-only exporter widens only the capture window to
x[-80.95,-79.25], z[218.90,223.15], while retaining original host
checks and disabled candidate staging. Its native run is not included.
Next, capture this region and locate a farther southern tie on lawful
original grades; explicitly prove any regraded northern return against
the fixed hard anchor rather than widening uniformly. No route or
mileage credit is implied.

```sh
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_north_pocket.py |
  cmp - docs/breakwater-docks/qa/n04-va-y04-s81-north-pocket.json
N04_VA_MOUNTED_EXPORT=/tmp/n04-s81-wider-source.json godot --headless \
  --path . --disable-render-loop --fixed-fps 60 \
  -s tests/n04_va_y04_s81_wider_source_faces.gd
```
