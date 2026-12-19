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

# Research navigation and active map clarification
The user's latest clarification selects the newer dockyard map as production world. Preserve its latest saved roads and stunts; the five-lane lab is a test fixture, not a replacement map. Locate actual saved map before editing. After mandatory handoff and plan reads, use [PROJECT_INDEX.md](PROJECT_INDEX.md) for task-specific research and [tools/PROJECT_STATUS.md](tools/PROJECT_STATUS.md) for research status. Do not reread unrelated research or repeat completed work.
