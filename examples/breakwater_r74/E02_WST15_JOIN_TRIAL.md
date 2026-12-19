# E02 WST15 bypass: closed road connection trial

`BreakwaterR74E02WstJoinTrialQA.tscn` is an opt-in QA scene, not the
playable map. It joins the old E02 test blocks across their s79–96 gap.
The s52 and s145 outer caps remain. The original `BreakwaterR74E02QA.tscn`
still has four caps and keeps its two stretches separate. J07, J17,
J18, PC03 and PC35 stay held. WST15 itself is neither moved nor opened.

The as-surveyed centreline leaves the 7.3 m asphalt just 19.3 mm from
the WST15 reserve and its full formation offset self-intersects. The
trial uses a local quintic horizontal tie between s59 and 119 with
unchanged survey heights, 7.3 m asphalt, both kerbs and both 1.8 m
footways. The 17 m new link forms 93 m of continuous nominal chainage
(not physical arc length around the realignment). The original
material finish is reused; original scene dressings remain in the
original scene, not repositioned in the test. The candidate clears
the WST15 reserve by 1.267 m in plan, with a minimum local radius
of 15.564 m and 5.164 m maximum centreline shift.

## Results

[Native geometry and reservation audit](../../docs/breakwater-docks/qa/e02-wst15-join-native.json):
43,594/43,594 checks, 14,310 floor probes, 530 preserved collision-shape
fingerprints, 773 protected footprints, 1.267 m actual WST15 clearance
and no inner cap walls. The first outer feather tessellation failed
25 height checks; denser outer runouts corrected those without changing
the carriageway, gate, or older scene. Maximum final height error was
1.895 mm; WST15 sample drift was 0.00143 mm. The original E02 native gate
passed all 26,951 assertions.

[Stock rider evidence](../../docs/breakwater-docks/qa/e02-wst15-join-stock.json):
all 18 brake traversals crossed the former gap in both directions, all
30 stops completed and no wheel rays missed. Strict contact remains
**25/48**: 272 flags, including 57 within the old gap. All cast
back to the same pavement within 1.898 mm. These remain strict failures,
with no controller tuning or exception. Not ride-ready.

## Reproduce

```sh
E02_JOIN_FOOTPRINT=/tmp/e02-join-footprint.json godot --headless --disable-render-loop \
  --fixed-fps 60 --path . -s tests/e02_wst15_join_trial.gd
/usr/bin/python3 tools/breakwater_qa/east_link_reservations.py \
  --native /tmp/e02-join-footprint.json
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74E02WstJoinTrialQA.tscn \
  e02_center_at e02_right_at E02WstJoinCarriageway/Collision e02_terminal_guard \
  52 145 3.65 --unbraked-hold --full-span-time
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_e02_terrain_gate.gd
```

The footprint tool also reports why the three E03 gaps may not be
bridged as straightforward ribbons: the actual asphalt polygon would
intersect J19/E05, the PC05/PC33 crossing reserve including ground
paths, or J20/E06. None has been modeled as a through route.
