# N05 / B03 shared-grade feasibility (held, no new road)

The unresolved s139–148 interval is adjacent to the B03 staff-welfare entrance,
not a traffic crossing. The compact survey-aligned feather overlaps the two
protected footprints by about .0198 m² each; neither its asphalt nor kerb
overlaps them. Do not resolve this by paving into the corridor.

The shorter clearance option introduces a tight 4.67 m radius and does not
provide a convincing 10 mph layout. Prefer investigating the longer C2 offset
transition, which matches the pre-existing east alignment by s158.75, avoids
the immediate return bend and clears B03 by at least .70 m in the sampled plan.
It would alter more predecessor-owned formation; it has no runtime acceptance.

Keep the surveyed mouth at y=.894 m. The standard apron would need 11.72%
maximum cubic grade to reach it in the .901 m interval outside the old reserve.
For the design target of 5%, the apron trace must be no higher than y=.92404 m,
about 40.4 mm below the unmodified top. It remains above adjacent asphalt.
Neither the width, crossfall, drainage nor full entrance assembly has been
approved. This is not a proposal to open a road crossing.

The 56 actual Campus Verge and 94 actual Stores-to-Shed old cut rings are
exported by the Godot registry without placing the map in the scene tree. OGR
classifies 1,787 distinct protected B03 witnesses outside both old N05 formation
and either new concept. A point outside N05 geometry can still hit the original
macro terrain or W6 floor. In the loaded comparison, record layers and topology
before touching them; preserve each outside old-empty point as empty and every
supported point with its actual owning surface. Test (-182,-38) explicitly with
vertical rays and sub-cell offsets. Its prior illegal extra macro floor was
well away from the road change, so a clearance calculation alone is insufficient.

Reproduce from repo root (imported project and GDAL Python bindings):

```sh
godot --headless --disable-render-loop --script tests/n05_b03_old_footprints_export.gd >/tmp/n05-b03-old-cuts.log
/usr/bin/python3 tools/breakwater_qa/n05_b03_shared_grade.py /tmp/n05-b03-old-cuts.log --verify
```

No road is added, no cap is moved and no pedestrian or traffic route opens.
