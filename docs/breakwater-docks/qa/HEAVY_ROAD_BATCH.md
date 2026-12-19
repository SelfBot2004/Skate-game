# Breakwater Docks: heavy road preview batch

This batch follows the project survey, not an extrapolated
road network. R7.1 station coordinates and elevations, R7.4 profile
overrides, R7.2 registered widths, holds and crossing ribbons remain
authoritative. Curve geometry is generated from the station profile.
Hard-surface metres count only the published preview's new centreline
intervals: no feathers, duplicate lanes, adjacent walk lengths or
previous trial links.

`BreakwaterR74HeavyRoadBatchQA.tscn` extends the current Pass 4 district.
Its one native macro surface owns the terrain cuts. Asphalt, kerbs, walk
or maintenance shoulders and shaped feather tie-ins have separate
real collision regions. Two tested physical holds per span keep it
isolated. Maintenance shoulders are temporary, not pedestrian routes;
pass markings, drains at their design cross-sections and live traffic
remain separate work. Nothing in the default game or Android build
was changed by this fixture.

## Result

**584.75m of new hard surface** across 34 capped
spans on 18 surveyed roads. This is 415.25m short of 1km.
The [additive audit](road-additive-batch.json) confirms no overlap with the previous
published or opt-in intervals, old holds, or peer formations.

- [Combined native terrain](heavy-road-batch-native.json): 16,666
  checks, all 897 preserved collider shapes outside
  the macro and 10,257 floor columns outside changed roads.
- [Terminal guards](road-batch-caps.json): all 68 caps,
  3,536 exact-body rays and 1,496
  swept stops passed. [Isolated trimmed N02 replay](road-batch-n02-isolated-caps.json)
  independently passes both caps.
- [South district proof](south-road-batch-native.json): 180.50m,
  11 spans and 22 physical caps, including the corrected N06 edge.

## Why this pass does not reach 1 km

The independent ledger gives 3,833.007m surveyed, of which 1,174.65m
was already in the public road ledger and another 40.50m was present
only in prior opt-in joins. From the remaining 2,617.857m, 663.157m is
inside registered chainage holds. The previous conservative screen's
union was just 618m before checking final shoulders, peer formations,
existing asset footprints and actual Godot surfaces. The shortage
cannot be made up by counting double or relaxing clearance. Even a
kerb-only exploratory check does not approve a build or a connection.
Target the longer blocked approaches only after the associated
junctions, protected pedestrian links and stunt corridors are designed
and verified together.

## Reproduce from the project root

```sh
godot --headless --editor --import --path . --quit
scene=res://examples/breakwater_r74/road_batch/BreakwaterR74HeavyRoadBatchQA.tscn
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_heavy_road_batch_gate.gd
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_road_batch_holds_gate.gd -- "$scene"
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_road_batch_stock.gd -- "$scene"
```

The three gates are distinct: geometry + preservation, physical caps,
and stock controller. A cap hit does not waive a strict floor-contact
flag. The trial stays closed. In the [two-span stock sample](road-batch-stock-sample.json),
the controller met all four exact terminal stops, but only four of eight
strict trials passed: ten floor-contact flags persisted. This does not
approve riding any of the preview as a live route.

## Change log from the first formation sweep

- **N01 start:** moved from s1.50 to s3.00 after the initial width
  extended off the authored land boundary. The checked footprint now
  stays at least 0.697m within the land edge.
- **N02 start:** moved from s17.75 to s19.75 after three capsule
  approaches hit old macro terrain before the start panel. The narrowed
  length passed an isolated repeat against the intended two panels.
- **E02:** shortened the lower strip to leave meaningful surveyed peer
  clearance (about 0.535m, previously 0.126m).
- **N06 beyond J14:** retained full roadway width on the 6.5m segment
  but withdrew the unbuilt wider temporary footway tie to protect the
  already-built N02 sidewalk. Its two narrow shoulders are not pedestrian
  openings.
- **J22:** [shared approach preflight](J22_SHARED_APPROACH.md) found
  intertwined W404 and K5-02 crossing reserves; no speculative shortcut,
  shared plateau or freight opening was installed. The actual yard
  and stand-alone existing road fixtures remain available separately.
- **E02Upper seam:** the old s30.50 interior mesh row reproduced a
  short vertical ray miss at +2.3725m. Splitting that row at s30.375 and
  s30.625 keeps the surveyed grade, width and hard extent unchanged.
  [Isolated native A/B](e02-upper-mesh-slice.json) recovered both duplicate
  controlled misses and passed all 860 rays around the three seam positions.
  Reproduce the repaired-side check with `godot --headless --path . -s tests/e02_upper_mesh_slice_gate.gd`.
