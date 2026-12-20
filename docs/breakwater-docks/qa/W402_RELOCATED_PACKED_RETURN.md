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

## Native compact proof at the pavement edge

An isolated Godot 4.8.stable.official.6b1d9928d test uses two real concave
collision bodies with back-face hits disabled (1,616 replacement and 30
original pavement faces). All 1,646 face-centre casts hit the correct
owner; excluding that owner leaves no second floor. All 45 pairs of
seam probes, at 2 mm from each side, hit the corresponding owners.
5,029 checks passed. Worst face-centre height error: 0.002146 mm; worst
near-seam height residual: 0.024438 mm. No terrain or stock rider loaded.

```sh
/usr/bin/python3 -B tools/breakwater_qa/w402_relocated_exact_end_rings.py \
  --payload /tmp/w402-return-mesh.json docs/breakwater-docks/qa/w402-relocated-deck-source.json
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tools/breakwater_qa/w402_relocated_deck_compact.gd -- /tmp/w402-return-mesh.json
```

Negative control: raising the replacement's interior deck-edge pins by
20 mm (without moving the original pavement or reference pins) fails
the native ring-height checks, as expected.
