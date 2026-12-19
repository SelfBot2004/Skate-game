# E03 east service approach toward J17

This optional CP22 scene stages 24.5 m of hard roadway (chainage 198.75–223.25 m)
and a 27 m formation (197.5–224.5 m). It preserves a 7 m carriageway and a south
footway; the north side is a narrow maintenance apron, not a second footway.
Both terminals remain physically capped. Neither J20 behind the approach nor J17
ahead is connected. The formation ends 41.71 m from the J17 center.

The independent GDAL/OGR survey finds no footprint intersections and confirms
0.634 m raw clearance to the W6-B21 pedestrian reserve. The authoring geometry
also checks against a padded W6-B21 and ACC-B21 reserve; no reserved access is open.

From the Godot 4.8 project root:

```sh
godot --headless --editor --import --path . --quit
godot --headless --path . --disable-render-loop --fixed-fps 60 --script res://tests/e03_j17_approach_recovered_gate.gd
python3 tools/breakwater_qa/e03_j17_approach_survey.py
godot --headless --path . --disable-render-loop --fixed-fps 60 --script res://tests/breakwater_r74_n04_native_ride.gd -- res://examples/breakwater_r74/BreakwaterR74E03J17ApproachRecoveredQA.tscn e03_j17_approach_center_at e03_j17_approach_right_at E03J17ApproachCarriageway/Collision e03_j17_approach_terminal_guard e03_j17_approach_spans 0 3.5 --spot --unbraked-hold
```

The native gate is a collision and reserve test, not visual or Android QA.

- Native Godot: 22,189/22,189 checks passed, maximum floor difference 1.939 mm,
  zero measured drift on protected controls, 640 inherited collision shapes retained.
- Unmodified stock rider: **15/30 strict pass**, 108 floor-loss events in the
  lower-chainage direction, zero wheel-ray misses. All six unbraked approaches
  contacted their intended terminal guard and settled. Ten terminal rays passed;
  shortest braked stop reserve 4.688 m.
- Keep the section closed; do not use the geometry pass to override stock failures.
  No visual/device QA or integration with other recovered road fixtures.
