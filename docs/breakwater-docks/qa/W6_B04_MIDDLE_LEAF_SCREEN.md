# W6-B04 middle leaf (unmounted)

The exact GDAL screen finds one 6.25 m candidate on z=-42 m, x=-142.50
to -136.25 m. The reserved deck is 2.00 m clear with two 0.16 m kerbs.
The deck is 14.50 square metres. The closest footprints are W6-B03
(0.477853 m) and FT04 (0.583001 m), outside the 0.40 m screen threshold.
ACC-B04 and the surveyed N05 road are 31.500009 m and 11.266931 m away.
The screen includes the original N05 shed-link ACC-B04 and W6-B04 floor
probe positions, not just the mapped reserve outlines.

The opt-in fixture has now passed the separate [native gate](W6_B04_NATIVE.md).
This GDAL report verifies the reservation footprint only; native results
are recorded separately and do not open either end.

Reproduce the exact plan check from repository root:
```sh
/usr/bin/python3 tools/breakwater_qa/w6_b04_plan_screen.py | cmp - docs/breakwater-docks/qa/w6-b04-plan-screen.json
```
