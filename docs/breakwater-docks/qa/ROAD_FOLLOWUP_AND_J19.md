# Breakwater Docks: road follow-up and the J19 grade trial

The surveyed road plan still governs the alignments, width, and protected
walking and skate routes. The work here is deliberately split: additional
closed road strips can be counted by their survey chainage; a disconnected
junction grade pad cannot count as a new link.

## Results

**60.25 m new**, split 30.50 m north, 12.00 m east, and
17.75 m reserve. Nine new spans bring the two recent batches to 645 m
of surveyed centreline. No extra metres are credited to J19.

- [Combined original and follow-up geometry](road-followup-native.json):
  14,122 checks, 1,237 unchanged
  inherited non-macro collision shapes, 12,014
  preserved external floor columns. Exact installed caps are excluded
  only from downward pavement rays so their tops cannot be mistaken for
  asphalt. No other collider is excluded in these surface queries.
- [Combined barrier checks](road-followup-caps-native.json):
  86 physical caps, 4,472 exact body rays,
  1,892 bidirectional swept stops. All closed.
- The N01 maintenance strip exposed two exact triangulation seam witnesses.
  The final replay rechecks their original positions and a dense
  neighbourhood after changing only interior subdivisions; it does not
  move the survey footprint, lane width, grade profile or terminal stations.
- J19 [native surface](j19-closed-grade-native.json) is a
  **270.31 m²** opt-in capped grade trial, including
  174.28 m² asphalt. 8,480 exact region floor
  probes and 8,480 below-surface overlap
  checks passed, and 492 external
  controls stayed unchanged. The pad retains a 1.30 m setback from all
  three old portal planes. It is not a drive-through connection.
- J19 [three barriers](j19-pad-caps-native.json) pass all 499 native
  checks. The [stock rider trial](j19-pad-stock-native.json) stopped at
  the intended cap all nine times, but only seven runs passed the strict
  floor-contact gate. Existing barriers stay in place.

## Additional surveyed roads

`res://examples/breakwater_r74/road_batch_followup/BreakwaterRoadBatchFollowupQA.tscn`
inherits the 584.75 m batch. It explicitly loads the old five manifests,
then the two new ones: the first fixture's automatic discovery is
unchanged. `BreakwaterRoadReserveCompanionQA.tscn` extends that follow-up
with separately loaded reserve strips; it isn't another version of the
first batch.

The [additive follow-up plan](road-batch-followup-plan.json) and
[reserve screen](reserve-road-followup-plan.json) exclude previous
pavement, protected holds, overlapping candidates and tie-in feathers
from the new-length count. Some narrow segments are fit only for
closed service-shoulder previews; no permanent or continuous pedestrian
route has been built or opened there.

## J19

The earlier [shared-grade design](J19_SHARED_GRADE.md) identified a 2 m
rounded return and 8 m grade blend as the cleanest solution to the three
different asphalt crowns. This work is separate from the ordinary road
fixtures so the grade can be tested without opening the existing caps
or adding a second macro floor. The retained E03/E05 physical portal
and cap reference is in the [boundary audit](j19-boundary-audit.json).

## Reproduce the road checks

```sh
godot --headless --editor --import --path . --quit
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_road_batch_followup_gate.gd
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_road_reserve_companion_gate.gd
for fixture in BreakwaterRoadBatchFollowupQA BreakwaterRoadReserveCompanionQA; do
  godot --headless --disable-render-loop --fixed-fps 60 --path . \
    -s tests/breakwater_r74_road_batch_holds_gate.gd -- \
    "res://examples/breakwater_r74/road_batch_followup/$fixture.tscn"
done
```

All work is opt-in closed QA. No default game, existing road openings,
Android build, traffic or pedestrian connectivity change follows from
these tests.
