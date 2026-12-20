# N05 / B03 lower apron trial (not a path opening)

The original B03 mouth stays at y=.894 m. This tests whether an apron can be
lowered based on the existing shared-grade feasibility plan without placing
a collider in the protected ACC-B03/W6-B03 reserve. It is not a surveyed N05
alignment revision. The road stays capped, no crossings or routes open and
no metres are credited.

## OGR geometry

A nominal 2 m trial strip (1.996 m actual, insetting the ±1 m edges by
2 mm) stops 2 mm beyond the most protruding protected reserve edge.
Its exact corner polygon is compared against the union of both reserves.
The exact exterior run is .89903 m, with a flat crossfall and a
zero-slope cubic transition to y=.922968 m; its peak centreline gradient
is 4.833%. The distal end is still 81.224 mm above the conceptual asphalt
edge. It would require an approved shore-side tie, drainage, and a kerb
treatment; the grade achievement alone is not a route.

The mouth sweeps back at its sides. Independent longitudinal scans across
the width imply a gap of 2–951 mm between the rectangular trial and the
reserve boundary. This rectangular solution cannot be considered a
connected pedestrian link regardless of the grade. The exterior trial
polygon has zero CAD overlap and at least 1.95 mm clearance.

## Reproduction

Run on imported source `9b226e4fdb6b954efceb205edd896532abf460c8`, using GDAL
Python bindings and official Godot 4.8 stable. The script mounts the held
N06 reprofile baseline only once. It vertical-ray samples the original
protected controls and exact historical (-182,-38) column with neighbours
before and after adding a disposable concave apron inside that runtime.
It also checks a centroid per trial triangle from above for visible support,
pre-existing terrain obstruction, grade and height. The candidate is
collision-only and not production geometry.

```sh
q=docs/breakwater-docks/qa
/usr/bin/python3 "$q/plan_n05_b03_apron_trial.py" >/tmp/n05-b03-plan.json
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s "$q/n05_b03_apron_native_trial.gd" -- /tmp/n05-b03-plan.json
```

## Mounted outcome: reject this strip

Godot exited 1 as expected for the obstructed candidate. All 1,796 ray
observations matched exactly (1,787 surveyed protected sample positions and
a nine-point grid, with the central point deliberately repeated). The exact
historical (-182,-38) column stayed empty; rays in the ±50 mm grid preserved
each individual original floor/void result.

The candidate was the top collider at 305 of 320 centroids; 15 were covered
by existing R74Terrain/MacroFormationCollision. The maximum intrusion above
the trial plane was 0.92101 mm. Sampling the unobstructed candidate verified
maximum 4.82955% grade and maximum vertical centroid error 0.002862 mm.
These checks do not establish continuous traffic or skating support.

The seam gap and native floor overlap independently block this rectangular
candidate. The next geometry trial would need an exterior edge shaped to
the protected boundary plus a narrowly local terrain transition validated
against the original floor, not a raised patch or a change to the held
entrance. The existing road caps, pedestrian door and original terrain
remain untouched. No geometry is credited.

See [exact reduced measurements](n05-b03-apron-native-trial.json).
