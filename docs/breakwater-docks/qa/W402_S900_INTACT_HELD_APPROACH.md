# W402 held s9 approach: exact supports pass, continuous grade fails

Leaving the entire original collision intact (62 cut quads, 1,240
original triangles) and adding a separate 26 mm low-profile approach
to its true s9 outer ring works as a closed geometry diagnostic.
The complete frozen old 1,333 native records match exactly, including
all points, normal components, owners, shape slots and face numbers.
The new approach passed all 1,657 native samples (floor, second-owner,
s9 seam and grade), with 3.486014% peak running grade and ≤0.781298 mm
surface residual. The actual emitted GDAL candidate is on land with
zero area overlap with W402 and 1,128 protected guards; existing road
cut/stop clearances are 0.431049 m / 0.438784 m. Ten capsule sweeps at
the temporary s7.97 outside stop and 20 at the two original stops
all passed. Neither original stop was removed.

Despite this, the old s9–10 source blend reaches 14.446880% on its
usable deck, independently failing continuous route grade. This
alternating native test records no new metres or route opening.
Use the separate east side route plan, not the too-steep original
fade, for the next coordinated construction.

```sh
git apply docs/breakwater-docks/qa/w402-s900-intact-weld-reproducer.patch
W402_WITNESS=/tmp/w402-intact godot --headless --path . --disable-render-loop \
  --fixed-fps 60 -s tests/w402_intact_candidate.gd
/usr/bin/python3 -B tools/breakwater_qa/w402_capture_signatures.py compare \
  /tmp/w402-intact_candidate.json HEAD --baseline \
  docs/breakwater-docks/qa/w402-original-native-signatures.json
```
