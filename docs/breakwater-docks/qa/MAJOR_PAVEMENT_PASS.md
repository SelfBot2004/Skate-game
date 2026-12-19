# Breakwater Docks: major footway and kerb pass

This pass treats pavement as pedestrian footways, not carriageway metres.
These native Godot review scenes are separate and opt-in. The build does
not connect them into one open route, alter the default playable map,
remove protected crossings, or assert real-world design compliance.

**157.27 m of new footways** passed native tests across 3 optional fixtures. The [evidence ledger](footway-pass-summary.json) verifies each credited length directly from the native gate.

| Area | New length | Clear width | Build and hold scope |
| --- | ---: | ---: | --- |
| N08 and B14 (W6-B14) | 17.02 m | 2.0 m | Staggered concrete slabs, two modelled kerbs, no change to PC49. |
| Eastern quay approach (K3-04, W6-B20) | 95.75 m | 2.0–3.5 m | Three shared-path sections and a protected entrance footway; eight held ends. |
| Welfare and warehouses (W3-03) | 44.50 m | 2.5 m | Two concrete sections with modelled edges, stopping short of the reserved staff entrance. |


## Kerbs and real crossing locations

- [J19–E05 footway QA](J19_JOINED_FOOTWAY.md) tested both existing
  connected 1.8 m walks with 462 single-owner floor rays and 210
  clearance capsules. The worst measured seam step was 0.060 mm.
  All three outer barriers and the asphalt stay unchanged. The nearest
  surveyed crossing, PC18, is 13.393 m beyond that end barrier.
  It did not get a false dropped mouth or tactile pad.
- The [standalone kerb kit](dropped-kerb-module-native.json) provides
  a 125 mm ordinary kerb, an 8 mm low lip, a 1.50 m crossing throat,
  1.20 m tapers and a 1.80 m walk. Tactile studs are distinct visual
  geometry, not bumps in the skater's collider. Collision is opt-in.
  The kit does not open or install any map crossing by itself.

## Western trial still on hold

Separately, 111.25 m of candidate W402/W404 concrete passed the isolated
Godot mesh and exact footprint checks. The full district comparison timed
out. It is not counted or included as a live or validated fixture here.
Its longer native replay is a separate follow-up.

## How to extend the pass

[Survey and overlap inventory](footway-clearance-inventory.json)
indexes 62 authored footways. It separately identifies overlapping
pedestrian corridors, retained street and crossing reserves, building
thresholds and skate lines. Shared alignments need one planned floor;
do not add a second slab because another route mentions the same place.
The inventory measures the plan, not construction completion.

The covered lengths above are native hard-surface lengths in separate
fixtures, not an addition to the road-centreline counter. Any remaining
controlled pedestrian access needs a joined threshold, consistent grade,
native surface and clearance proof, then a dedicated crossing release.
No phone performance or Android visual approval is implied.
