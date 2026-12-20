# J19 north and south walking seams, original held host

On exact source f6916f40c87a34c3542093d4dceca721919bc0f2,
the original three-arm host passed all 3,425 native checks (exit 0,
107 s, Godot 4.8.stable.official.6b1d9928d at fixed 60 Hz).
The tested gameplay/fixture geometry is unchanged at f969921f.
Every sampled north/south footway metric equals the compact replay:
924 sole supports, 420 standing-capsule clearances, 24 bidirectional
chest-height clearance rays, ordinary upstands 118.595–119.664 mm,
and a worst seam delta of 0.028611 mm over a 16 mm bracket.
One macro owner remains. No structural or route edits were made.

All three original limits were verified physically by ten
bidirectional stop-ray hits each: E03 West s28.16, E03 Mid s123.09,
E05 s27.59. These are rays, not stock-rider traversals or swept
body credit. No barriers were moved, no tactile crossing added,
and no walkable metres or public route unlocked.

The scratch import cache was warmed from byte-identical originals
(223 compatible sidecars; 147 derived images from byte-identical source
GLBs). No decorative dependency errors appeared. A single ObjectDB
instance cleanup warning printed after the completed assertions;
this run does not establish leak-free teardown or Android behavior.

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/j19_north_south_walk_gate.gd -- --full |
  sed -n 's/^J19_NS_WALK //p' | /usr/bin/python3 -m json.tool --sort-keys |
  cmp - docs/breakwater-docks/qa/j19-north-south-walk-full.json
```
