> R8 is the current execution layer: [plan](../R8/IMPLEMENTATION_PLAN.md), [source index](../R8/SOURCE_INDEX.md), [tracker](../R8/CONSTRUCTION_TRACKER.json). R7.1–R7.4 design coordinates and holds unchanged. Old HTML remains R7.1; apply overlays explicitly.

# Breakwater Docks R7.1 — Coda construction handover

R7.1 supersedes R7 as the planning baseline. Use the revised coordinate plan and its `current_registers`, R7.1 terrain, parking and audit. The HTML embeds the same coordinate data. Prior engineering and architecture documents are supporting context only: where layouts differ, R7.1 controls. No Godot runtime scene has been changed.

## Corrective pass
- 897 mapped entries; 21 revised route alignments; four road hubs moved clear of carriageways; W402 connected to K5-08.
- 58 crossing intervals, zero complex intervals by the centreline screen (>9 m or multi-road overlap), zero route endpoints within carriageways.
- Shared and skating networks each have one connected component. Independent walking-only network has 18 components; shared connections must genuinely provide pedestrian-priority access.
- CV16, CV20 and T38 reconnected; no unconnected stunt links. No new hard/stunt-envelope conflicts on changed routes.
- Five local parking courts P71–P75 have 2 m rear pedestrian strips; no road or stunt overlaps. Keep 27 building parking allocations, 81 proposed car bays and four HGV bays.
- Retain all eight hero attractions, 87 architectural ground stunt reservations, 315 asset types, 250,889 m² purposeful land allocation.

## Implementation order
1. Build macro terrain, harbour, excavations and quay structures; engineer local levels, drainage, pavement transitions and retaining walls. The elevation grid is synthetic, not a survey.
2. Construct roads, paths and parking, then resolve each of the 58 crossing reservations with actual geometry, visibility, vehicle swept paths and accessible kerb transitions. Check local driveways, transfer aisles and P04. Do not assume connected 2D footprints are walkable.
3. Build the 27 functional buildings, their servicing, architectural details, utilities, waste storage, freight and rail elements; use the asset register and verify licences. Preserve road and skate clearance.
4. Construct integrated stunt features and the eight major attractions with dimensioned approaches, recovery, collision and support; ensure ship access without compulsory tricks. Keep loop/oververt isolated until validated.
5. Add dressing, lighting and weathering; test pedestrian routes and skate loops at board height, camera clearance, real device frame time and memory. Retain high-quality masters and 1440p option.

## Release gates
No claim of UK statutory compliance, finished accessibility, or actual rideability is supported by the planning screen. Validate local gradients and drainage, swept paths, crossing details, structural assemblies, accessible parking, collision and stunt physics in Godot. Do not silently merge earlier alignment data over the current registers. Record every failed check and fix before declaring the port ready. Preserve the current playable scene until the new version passes regression tests.

## R7.2 traffic supplement (read before road construction)
Use [traffic and detail specification](R7_2_Traffic_and_Detail_Spec.md) and [coordinate register](R7_2_Traffic_and_Detail_Register.json) for current marking, crossing deduplication, gate and junction decisions. Geometry fixes marked hold remain outstanding; this is not a revised base map.

## R7.3 whole-map correction overlay
Apply [coordinate corrections](R7_3_Whole_Map_Corrections.json) and [whole-map audit](R7_3_Whole_Map_Audit.md) after R7.2. Base R7.1 and HTML are unchanged; update derived data after overlay application. Outstanding engineering gates remain.

## R7.4 regression and architectural stunt preservation
Apply [R7.4 integration register](R7_4_Integration_and_Stunt_Register.json) and [whole-map regression](R7_4_Whole_Map_Regression.md) after R7.3. This is the current per-feature construction and changed-level authority; keep prior geometry except stated overlays. All eight major attraction groups and 87 ground reservations retained. Do not instantiate SH09 or open held features. No runtime scene changed.
