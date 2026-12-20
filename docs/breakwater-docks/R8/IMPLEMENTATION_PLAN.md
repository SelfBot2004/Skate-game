> **Road and civil acceleration:** [Mandatory civil tool workflow](../qa/CIVIL_TOOL_EXECUTION.md) governs roads, pavements, terrain joins, junctions, markings, crossings, parking and street infrastructure. Use proven GIS/native generation and diagnostics actively; Road Generator is layout-only until an exact profile adapter passes native and stock tests. Preserve all holds and survey geometry.

> **Mandatory active plugin use (user direction, 2026-12-20):** Follow [plugin execution policy](../../../tools/PLUGIN_EXECUTION_POLICY.md) at P0 and during every applicable construction package. Reuse pinned caches, enable and smoke-test a useful subset, then apply it to real project tasks in the same session. Do not merely research or download tools. Record actual-use evidence and measured benefit; fall back to native automation if blocked. All R7.4 holds and QA gates remain binding.

# Breakwater Docks — R8 construction and implementation
2026-12-20. R8 is an execution revision, NOT a map redesign.

## Authority and scope
Use R7.1 coordinates, then R7.2 traffic, R7.3 corrections, R7.4 integration/levels in that order. Preserve existing IDs, geometry, holds and tests; only explicit overrides apply. R7.1 HTML is historical, not a consolidated view. See SOURCE_INDEX.md and CONSTRUCTION_TRACKER.json. The detailed bounded British port is the principal production map. Older lab/arena concepts remain test or later optional venues. Original offline Android landscape sandbox, no accounts, ads, monetisation, compulsory missions or multiplayer. Preserve manual/assisted/auto tricks, character/board customisation, replay, controls, instant reset. Galaxy A15 5G, Godot Compatibility, 60Hz physics, sustained 30 FPS baseline, 60 stretch. Verify actual toolchain (handoff reports Godot 4.8); 1440p option only after measurement.

## Branch control
Road handoff a01dcdbd21611848efaf65afa91d10b2962d7b04; development 217912bf5f261eed90d017f20bb7a47b559bbef5; common ancestor ac189258663ff54ea7cfc9088d47e712a3dbc767. Road handoff has 198 unique commits, development 19. Use road handoff as production construction source, selective integration in disposable branch/worktree. No blind merge, no main changes, no public releases or private assets exposed. See BRANCH_INTEGRATION.md.

## Dependency-driven execution
| Gate | Dependencies | Deliverable and acceptance |
|---|---|---|
| P0 Baseline | none | Inspect HEAD, source/locks and actual toolchain; import, reproduce existing native, stock rider and lab regressions; isolate development-only work. |
| P1 Civil geometry/contact | P0 | Finish station gaps, common terrain/junction owners, grades, kerbs, drainage, swept paths, markings and footways. Test contact/stopping, preserve closures. |
| P2 Buildings | P0; local P1 | B-ID footprint/foundation, level thresholds, facade/roof, selected interiors, utilities/waste, parking, service and emergency access, collision and LOD. |
| P3 Architectural stunts | local P1/P2 | Each T-ID host and envelope, continuous surface, independent rail/support, speed approach, clearance, recovery, bypass and stock gate. |
| P4 Heroes | P0; local P1 | Dimensioned opt-in fixtures, structural and access details, landing/return, camera/bail; H05/H08 held, SH09 deferred. |
| P5 Dressing | P0; local P1–P4 | Reconcile A-IDs/manifests before acquisition, verified licenses/hashes/import, fit/clearance, materials/audio/lighting and cost. |
| P6 District assembly | P1–P5 relevant subset | Combine compatible sections under one terrain owner, connect pedestrian and skate routes, full native/stock regression, stream by district; open only approved features. |
| P7 Gameplay/Android | P0; P6 vertical slice | Keep lab fallback; integrate selector/spawns, touch, camera, tricks, cosmetics, settings, replay, audio, profiling and private export. |
| P8 Release | P6/P7 | Full map, asset/license, QA and Android validation; physical A15 evidence; exact artifact and approvals. |

## Construction contract
- Preserve 27 functional buildings plus conditional B28, 81 car bays, four HGV bays, 22 roads, 25 junctions, 52 physical crossings, 62 registered paths, 87 ground stunt reservations, eight hero groups/ten reservations. Keep full 137m mega-ramp, 12m giant quarter, 8m vert halfpipe, 6m spherical bowl and graving dock, boardable freighter, rooftop circuit, retired loading area, container canyon, 8m experimental loop. No downsizing or generic substitutes.
- Common datum, breaklines, drainage and one collision owner. Never stack full opt-in fixtures. Protect independent walking routes, active freight, emergency access, vehicle manoeuvring, local thresholds B03/B25, P04 transfer and 2m rear strips P71–P75. No fixed waste facilities in held envelopes. Treat traffic detail as visual until operational validation.
- Build district-by-district: coherent road/footway/entrance/stunt loop with safe rolling return. Keep purposeful land use and clear public paths; every building has functional servicing, access, utilities, parking and a reason for interior scope. Integrated stunts belong in actual terraces, retaining walls, landscape, kerbs and other architecture, not generic freestanding replacements. Protect approach, landing, camera, bails and alternate exits.
- Use existing builders, source manifests and asset locks first. Verify scale, pivots, author/license/source/hash, UV/materials, collision, surface/grind metadata, LOD, placement and clearances. Off-repo staged packages are not guaranteed available. Native fallbacks over incompatible add-ons. No paid or unlicensed assets.
- Stream spatial chunks, use atlas/batching/MultiMesh, visible LOD independent of invariant skate collision, fast traversal prefetch and safe fallback. Baked AO/lighting, restrained normals and shadows; no expensive default effects. 540p/720p profiles, native UI. Legacy 150 draws, 150k visible tris, 250MB texture residency are provisional budgets. Profile physical Android p95 and thermal soak; do not infer phone FPS from desktop.
- Never weaken stock acceptance or count geometry tests as rider passes. Reproduce contact flags with telemetry; compare unchanged stock and candidates. Three failed attempts per defect then change approach or hold. Every package records exact SHA, feature IDs, evidence, commands, version/exit, PASS/FAIL/NOT RUN, retained closures and next action. Separate planned/candidate/native/visual/stock/integrated/released. No map-wide completion percentage from isolated fixtures.

## Immediate queue
1. Re-read live ledgers, run CP22 and targeted failed stock tests plus legacy lab; record environment and actual results.
2. Select a bounded district interface; solve grade/ownership/contact and walk access. Review N05/B03/B04 and N07/B05 entrances before building fit; preserve N04/Y04/Y05, E04/P71, E06/P72 and N10 parking reservations.
3. Parallel where possible: B01–B27 evidence audit, A001–A315 manifest reconciliation, isolated development hero review, tool locks. No acquisition quota or redundant recreation.
4. Assemble one closed district preview; prove approved pedestrian/skate return loops; expand incrementally.
5. Reserve 30% of session resources for QA, commits, private artifact and handoff; stop new tasks at 40%, freeze at 30%. No APK or phone claim without actual evidence.

This revision is planning and evidence indexing only, not new runtime approval.
