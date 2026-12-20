# W402 relocated return: packed deck-edge screen

The 14.25–17.25 m return now has a graded mesh with 1,616 faces and all
16 original source rings. The GDAL projection of its binary32 coordinates
has zero overlap with retained pavement and no uncovered area in the
existing kerb and shoulder replacement. Maximum face grade is 5.112829%
against 5.3%; the nearest of 1,128 reserved guards is 3.889627 m away.

The source rings were reconstructed with the original Godot walk kernels:
all 62 source cut quadrilaterals matched the archived original native
capture exactly. This does not prove the new interface to the full terrain.
No world cut, collision change, barrier change, route opening or distance
credit. Next capture and fit the original macro terrain and compare its
native support before any held preview is mounted.

```sh
/usr/bin/python3 -B tools/breakwater_qa/w402_relocated_exact_end_rings.py \
  docs/breakwater-docks/qa/w402-relocated-deck-source.json
```
