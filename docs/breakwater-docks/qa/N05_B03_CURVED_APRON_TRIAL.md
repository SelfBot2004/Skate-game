# N05 B03 curved apron and local terrain trial

This trial follows the exact exterior edge of the union of the protected
ACC-B03 and W6-B03 survey reservations, keeping the source reserve and B03
mouth datum unchanged. It is not a surveyed N05 road change or an approved
footway connection. The earlier rectangular apron independently failed its
approach seam and clearance against the existing native macro floor.

An exact OGR line intersection selects the last occupied reserve position
on each transverse strip. That avoids a false approach boundary when the
line leaves and re-enters the merged reserve. OGR vertices seed all strip
breakpoints; the final cut polygon must have empty intersection with the
survey union. It leaves a 4 mm setback along its approaches at the 4,587
checking stations rather than the rectangular 2–951 mm gap. Minimum
perpendicular clearance is only 0.176 mm and is **not accepted** as a
production tolerance. The patch is 1.996 m wide and 2.208410 m² in plan.
The survey mouth remains at y=.894 m. A flat apron heel transitions to a
4.833% max design grade over its shortest available 0.897 m, ending at
y=.922899 m, still 81.16 mm above the conceptual asphalt edge. It does not
modify asphalt, any cap or the original held entrance.

The mounted test targets only local macro-collider faces of the disposable
held N06 baseline, withholding the new collider until native rays first
measure whether the footprint has actually been vacated. It preserves and
compares the 1,787 reserve witnesses and the historical (-182,-38) 50 mm
grid plus close witnesses along the protected rim. Ray acceptance checks
ground owner plus height within .05 mm and normal components within .00005;
the latter allows reconstruction noise from equivalent coplanar triangles.
No shipped source landscape nor path scene is changed by this probe. Its
footprint sampling is not an interval proof of every point or a ride test.
Door accessibility, kerb, drainage, materials and walk/stock-rider gates
remain unapproved regardless of probe status.

Reproduce against imported `ba81ddba3606844aab0375ad6fc4715ae909824f`, using
GDAL Python bindings and pinned official Godot 4.8 as usual:

```sh
q=docs/breakwater-docks/qa
/usr/bin/python3 "$q/plan_n05_b03_curved_apron.py" >/tmp/n05-curve.json
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s "$q/n05_b03_curved_native_trial.gd" -- /tmp/n05-curve.json
```

See [the evidence](n05-b03-curved-apron-trial.json) for the recorded
disposition. Any timeout or blocked floor is explicitly not a pass.

## Mounted result: rejected

The native gate exited 1. Nine original macro floor triangles in one
tile were cut, and 9,173 of 9,174 apron centroids subsequently had verified
single-owner apron support. One centroid retained the macro owner after
clip and in the final ray. The marker records its owner and count but not
its X/Z. Where exposed, the new collider measured 4.827% peak grade and
at most 0.00352 mm ray-height error.

Thirteen of 2,075 protected rays changed beyond tolerance. One previously
supported protected rim point became empty near (-195.99117,-37.37192);
the remaining mismatches retained the macro owner but had height and/or
normal drift, as recorded individually. The historical (-182,-38) point
remained empty. The 2D non-intersection assertion and correct apron grade
do not fix these native defects. No clearance, path, counted geometry or
production integration is approved.
