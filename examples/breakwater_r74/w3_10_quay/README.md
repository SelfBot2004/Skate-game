# W3-10 east district quayside approach footway

A separate Godot preview of the surveyed east-to-quay public path, with
2.50 m clear concrete and two formed kerbs besides each clear surface.

| Protected sector | Hard chainage | Hard length |
| --- | ---: | ---: |
| Workshop side | 74.75–84.75 m | 10.00 m |
| Transit shed west | 107.75–113.25 m | 5.50 m |
| Transit shed east | 124.00–133.75 m | 9.75 m |
| **Total** | | **25.25 m** |

One-metre terrain blends excluded. Work panels cap all six ends.
PC50, RT25, FT09, the B09 entrance, the E05/E02 roadway crossings and
K3 connections remain held. This does not form a through-route or
change road mileage, the default game, or prior QA scenes. No benches
or props are moved; no permanent accessibility certification is claimed.

The larger 43 m trial is not staged. The outside seam near station 74.25
missed a support ray, the rail-reserve candidate missed its centre floor
near 95.3935 m, and the longer eastern span did not survive the terrain
constructor’s native formation check. The bounded retry found an isolated
centreline hit miss at s77.654762 m; the W3-10 concrete divides its otherwise
unchanged linear crossfall plane at an internal knot 70 mm away from the
centre to remove the exact shared-edge ray ambiguity. No clearance or QA
tolerance was relaxed.

```sh
EAST_WALK_ENTRY=res://examples/breakwater_r74/w3_10_quay/W310QuayFootwayQA.tscn \
EAST_WALK_FOOTPRINT=/tmp/w310-native-export.json \
  godot --headless --disable-render-loop --fixed-fps 60 --script tests/east_footway_gate.gd
/usr/bin/python3 tools/breakwater_qa/w3_10_footprint.py /tmp/w310-native-export.json
```
