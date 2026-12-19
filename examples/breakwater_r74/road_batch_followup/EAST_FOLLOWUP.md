# Eastern road follow-up

This separate capped preview adds **12.00 m of surveyed hard surface** over
the previous 584.75 m batch. E01 s146.25–151.25 has all 7.30 m of asphalt
and a 1.8 m plus-offset footway. E05 s97.75–104.75 adds all 7.00 m of
asphalt and a 1.8 m minus-offset footway. The opposite sides are service
edges, not public walks. Each end feathers 1.25 m into native ground;
feathers and the gap to prior paving are not mileage.

The east survey screen checked all six routes against published and
previously previewed road extents, registered hold/crossing and building
access footprints, and existing asset footprints. No other independent
east span of at least 4 m passed with a complete carriageway and a
registered cross-section under these constraints. The two accepted road
slices are deliberately separate and too short to infer normal stock-rider
handling. They are not through routes or junctions.

Open `res://examples/breakwater_r74/road_batch_followup/EastFollowupRoadsQA.tscn`.
The original preview does not discover this manifest. This wrapper opts
into the original five manifests plus the east follow-up, using one
native macro terrain and existing cap emitter. No main scene change.

Reproduce in Godot from a clean checkout:

```sh
godot --headless --editor --import
EAST_EXTRA_EXPORT=/tmp/east-followup.json \
  godot --headless -s tests/east_followup_road_gate.gd
EAST_BASELINE_NATIVE=/tmp/east-pass4.json \
  godot --headless -s tests/east_baseline_footprints_dump.gd
E02_JOIN_FOOTPRINT=/tmp/e02-existing.json \
  godot --headless -s tests/e02_wst15_join_trial.gd
/usr/bin/python3 tools/breakwater_qa/east_followup_footprints.py \
  /tmp/east-followup.json /tmp/east-pass4.json /tmp/e02-existing.json
```
