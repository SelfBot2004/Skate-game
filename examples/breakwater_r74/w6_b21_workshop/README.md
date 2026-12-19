# W6-B21 workshop frontage: protected footway preview

Three opt-in pieces of the westbound R7.1 B21 entrance circulation path:

| Sector | Hard chainage | Concrete |
| --- | ---: | ---: |
| Workshop frontage | 7.50–16.75 m | 9.25 m |
| Middle | 24.00–40.75 m | 16.75 m |
| West | 48.75–90.00 m | 41.25 m |
| **Total** | | **67.25 m** |

Each piece has 2 m clear concrete, 125 mm modelled kerbs, 1.2% crossfall,
and separate 1 m terrain end blends not included in the hard lengths.
The six temporary panels physically close both ends of each piece. The RT10
and RT12 access interruptions, ACC-B21 threshold, and west K3 connection
remain untouched. This is not a continuous through-footway, crosswalk, or
road mileage. No street furniture was relocated. The normal game, previous
EastFootway scene, and J20 junction scene are unchanged.

The shared native terrain builder replaces macro triangles rather than
stacking support underneath the paving, and rejects existing batch road
formation intersections. The independent plan gate measures actual
exported paving cuts and panel polygons against protected crossings,
buildings, other routes, stunt/access reserves and the actual separate
J20 pad footprint. These checks do not certify universal accessibility,
drainage, phone performance, rider handling, or crosswalk safety.

```sh
EAST_WALK_ENTRY=res://examples/breakwater_r74/w6_b21_workshop/W6B21WorkshopFootwayQA.tscn \
EAST_WALK_FOOTPRINT=/tmp/w6-b21-native-export.json \
  godot --headless --disable-render-loop --fixed-fps 60 --script tests/east_footway_gate.gd
/usr/bin/python3 tools/breakwater_qa/w6_b21_footprint.py /tmp/w6-b21-native-export.json
```
