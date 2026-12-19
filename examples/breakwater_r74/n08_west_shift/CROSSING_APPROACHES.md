# N08 held approach ends at PC49 and PC24

`N08CrossingApproachesQA.tscn` is a **separate opt-in replacement** for
the 58.00 m continuous west-shift QA fixture only. The published fixture
and the earlier, separate 54.50 m southern carriageway trial are unchanged.

- New hard span s88.75–153.25: **64.50 m total**, **6.50 m additional** vs
  s93.50–151.50 (4.75 m at PC49, 1.75 m at PC24). Do not add the total
  metres of the two alternative northern fixtures together.
- The surveyed elevation and 7.0 m carriageway are unchanged. A 215 mm
  eastward alignment at the start tapers to zero from s92.5 to 101.5,
  without relocating flood mast FL04 or occupying W6-B14. The original
  .74 m westward alignment remains through the central part. Another
  150 mm westward enters gradually s145–152 to protect K3-22, K3-23 and
  K5-12. Neither fragment attempts to cross PC49 or PC24.
- Both physical outer holds exist in the new fixture, just inside the
  measured ends. Original closures in the old scenes are not edited.
  No new footway crossing, signs claiming priority, drain modification,
  real road connection, or playable change is included.

The [native and geometric evidence](../../../docs/breakwater-docks/qa/n08-crossing-approaches-native.json) is recorded separately. The independent plan-and-native footprint tool checks the full actual
formation triangles and exact terminal-panel footprints against original
building/access/land-use/stunt/light reservations plus registered 6 m
crossing / 8 m junction masks. Native floor and physical cap tests are
separate from stock controller playback. Respect any remaining stock
flags; this is not an access, release or Android approval. The [stock sample](../../../docs/breakwater-docks/qa/n08-crossing-approaches-stock.json) passed 3/4 strictly: both coasts and both physical stops; the lower-direction held floor flag occurred exactly on first cap contact. No wheel ray missed and the cap flag is not waived.

```sh
N08_CROSSING_FOOTPRINT=/tmp/n08-crossing-actual.json godot --headless \
  --disable-render-loop --fixed-fps 60 --path . -s tests/n08_crossing_approaches_gate.gd
/usr/bin/python3 tools/breakwater_qa/n08_crossing_approaches.py --native /tmp/n08-crossing-actual.json
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_road_batch_holds_gate.gd -- \
  res://examples/breakwater_r74/n08_west_shift/N08CrossingApproachesQA.tscn
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_road_batch_stock.gd -- \
  res://examples/breakwater_r74/n08_west_shift/N08CrossingApproachesQA.tscn N08WestShiftApproach
```
