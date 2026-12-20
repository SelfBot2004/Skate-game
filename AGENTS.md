> **Road and civil acceleration:** [Mandatory civil tool workflow](docs/breakwater-docks/qa/CIVIL_TOOL_EXECUTION.md) governs roads, pavements, terrain joins, junctions, markings, crossings, parking and street infrastructure. Use proven GIS/native generation and diagnostics actively; Road Generator is layout-only until an exact profile adapter passes native and stock tests. Preserve all holds and survey geometry.

> **Mandatory active plugin use (user direction, 2026-12-20):** Follow [plugin execution policy](tools/PLUGIN_EXECUTION_POLICY.md) at P0 and during every applicable construction package. Reuse pinned caches, enable and smoke-test a useful subset, then apply it to real project tasks in the same session. Do not merely research or download tools. Record actual-use evidence and measured benefit; fall back to native automation if blocked. All R7.4 holds and QA gates remain binding.

# Required R8 execution rules

> **Current R8 authority (2026-12-20):** Start at [PROJECT_INDEX.md](PROJECT_INDEX.md) and [R8 implementation plan](docs/breakwater-docks/R8/IMPLEMENTATION_PLAN.md). Use `breakwater-road-handoff` as construction baseline, not `development`. Keep R7.4 geometry, all holds and prior tests. Material below is retained for historical requirements and commands; where branch selection, sequencing, map priority or progress conflict, R8 governs. No new runtime approval.

1. Read R8 plan, source index, tracker and branch integration before editing; recheck actual HEAD. Never blindly merge development.
2. Use R7.1 → R7.2 → R7.3 → R7.4 overlay order. Preserve all stunt reservations, functional buildings and holds. R8 is execution only.
3. Reuse existing assets and fixtures; one terrain collision owner. Native and stock tests are separate. Do not lower thresholds, open held features or call preview finished.
4. Read setup locks, verify licenses, avoid paid tools, public releases and user-device installation without permission. Preserve 30% QA reserve and incremental commits; record failures and next actions.

---

## Historical agent requirements (R8 supersedes conflicting instructions)

# Required execution order and usage reserve
Read [EXTREME_HANDOFF.md](EXTREME_HANDOFF.md) FIRST. It supersedes older sequencing where they conflict. Protect 30% of the starting session budget for QA, commits, asset/APK uploads and handover. Commit/push incrementally. Do not redo committed QoL work except for actual defects. Inspect the current development HEAD, and verify rather than assume existing features work.

# Required full-project specification
Read [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md) before beginning. It governs the complete sandbox, map roster, manual/assisted/automatic tricks, accessible touch UI, character/board customisation, shader performance and release gates. This existing handoff describes the first physics milestone; do not treat that milestone as the entire game. Use the user's selected Astra 6.3 Extreme configuration if available; do not claim to change model or spawn agents unless actually supported. Additional optional features are pending user selection.

# Coda development handoff
Target Galaxy A15 5G, Godot 4 Compatibility, landscape, 30 FPS baseline and 60 FPS stretch. Keep private, offline and dependency-light. Work on development; do not touch unrelated repositories.

1. Import and compile this source; fix parsing/runtime errors first. Run --qa, record per-lane telemetry and actual Godot version. Never claim a test pass from Python reference checks alone.
2. Inspect the five slopes visually. Verify continuous contact, crest release, stable landing and correct energy changes. Fix collision tunnelling using swept motion/substeps only as necessary. Avoid artificial forward acceleration beyond push input and gravity. Add tests for 30/60 FPS render caps with fixed simulation timestep.
3. Assign lanes if agents available: physics/controller; rig and bail ragdoll; ramps/geometry; visual assets; UI/camera/replay; QA and Android packaging. Coordinate shared interfaces, preserve a rollback point.
4. Add 5 m quarterpipe, 8 m halfpipe, 12 m diameter loop (requires surface adhesion / inverted contact logic), giant staircase, alternate long gap ramps. Test each in isolation. Don't implement inverted loop by forcing normal floor snapping.
5. Add wheel probes, lean steering, realistic traction, pumping, air rotation, landings, bail logic and bounded ragdoll. Keep the simpler controller as baseline for comparisons. Verify collision reliability at 50, 100, 150 and 200 km/h via controlled test fixtures, not promises about natural ramp speeds.
6. Implement true simultaneous touch input, safe areas, camera collision, spawn selection, slow motion, replay and measured jump records. Use a simple original rigged skater and realistic ramp textures; avoid complex open world.
7. Add repeatable landing-angle tests, flat-road and slope energy checks, high-speed contact tests, respawn and soak tests. Capture actual run results, defects and fix attempts. No endless repair loops; change approach after three failed attempts.
8. Generate private Android debug APK with Godot export templates and SDK. Verify available emulators, record actual device/performance evidence separately. Do not deploy to user's phone without permission. No paid services, public releases or unrelated work.

Exit criterion for first milestone: a playable, stable mega-ramp build with real engine QA results and an APK where environment permits. Document unresolved issues and exact reproducible build steps.
