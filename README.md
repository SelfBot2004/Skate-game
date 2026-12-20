# SkateLab — Breakwater Docks development

> **Current R8 authority (2026-12-20):** Start at [PROJECT_INDEX.md](PROJECT_INDEX.md) and [R8 implementation plan](docs/breakwater-docks/R8/IMPLEMENTATION_PLAN.md). Use `breakwater-road-handoff` as construction baseline, not `development`. Keep R7.4 geometry, all holds and prior tests. Material below is retained for historical requirements and commands; where branch selection, sequencing, map priority or progress conflict, R8 governs. No new runtime approval.

## Current recorded state
R7.4 is the production design, with R8 coordinating implementation. Native closed previews cover 2,199.921 of 3,833.007 m surveyed road and 1,350.272557 m standalone path evidence. Separate fixtures, not a connected playable map. All junctions/crossings remain held for ordinary access. 27 functional buildings, 87 architectural ground reservations, eight hero groups and 315 asset types. No new APK or phone performance claim.

[Construction handoff](BREAKWATER_HANDOFF.md) contains real fixture commands. The older lab below is a regression baseline, not the current map status.

---

# SkateLab — physics laboratory 0.1

Original Godot 4 landscape 3D prototype for Galaxy A15 5G. Development branch: development. Import project.godot and run the main scene. No add-ons, network dependencies or external assets.

## Present in source
- Five independently selectable cosine-profile ramps: 3, 15, 35, 80, 150 metres, with flat starting platforms, continuous transitions, runout and curved kickers.
- CharacterBody3D hybrid skateboard controller with slope gravity, inertia, rolling drag, lateral traction, steering, braking, ollie, floor snap, and airborne gravity.
- Primitive visual skateboard and rider, generated geometry, chase camera and speed/airtime telemetry.
- Keyboard: W push, S brake, A/D steer, Space ollie, R respawn. Prototype supports independent per-finger input tracking and desktop GUI controls; simultaneous multitouch is not verified.
- Five-lane automated descent test, JSON report, exit code on failure.

## Run tests
    python3 tests/reference_checks.py
    godot --headless --path . --editor --import --quit
    godot --headless --path . -- --qa

The last command runs all five ramp descents and writes user://physics_qa.json. Treat timeouts or script errors as failure. Review actual trajectories and tighten criteria after observing baseline.

## Status
Previous prototype Python reference checks passed. GDScript parsing, gameplay, Android export and physical-device performance are unverified. No APK. Physics uses one capsule rather than wheel/truck rigid bodies. Ragdolls, halfpipes, tricks beyond ollie, replay, multitouch verification, high-speed sweep collision tests and final artwork remain outstanding. The 150 m ramp is deliberately unrealistic for stress testing.

## Quality-of-life source changes (2026-12-15)
- Auto push (off by default), brake priority, optional statistics, saved ramp selection, invalid-state and boundary recovery, cleared held inputs on respawn and focus loss.
- Pause/resume, automatic pause on loss of focus or app suspension; pause hides gameplay buttons. Escape toggles pause on keyboard.
- Close, chase and wide camera presets; km/h or mph display; 30/60 FPS render caps (fixed physics tick unchanged); large/standard and mirrored control layouts.
- Local settings are loaded with type validation and sensible defaults. Preferences do not affect --qa. HUD updates at approximately 10 Hz instead of every physics tick.
- data/design_catalog.json contains versioned design options, not connected UI or completed 3D assets. tests/validate_qa_report.py checks a real report for completeness and numerical sanity; a passing report alone does not establish provenance.

### Required verification before marking these features complete
1. Import Godot project, run reference tests and existing --qa; validate the generated report using the helper. Compare against pre-QoL commit; verify QA ignores saved settings.
2. Launch interactively; toggle auto push while moving and verify brake overrides it. Respawn while a control is held, leave/re-enter app while pushing, verify no sticky input and explicit resume.
3. Test pause while airborne, pause/resume without movement or jump, switch ramp while paused, and recover from out-of-bounds. Test all camera presets and both units.
4. Switch all size/mirror combinations; check Android safe areas, readability, and simultaneous touch. Independent per-finger input is implemented in source; verify native multitouch, cancellation, drag and mouse-emulation interactions.
5. Toggle both FPS caps, relaunch and verify every preference, test missing/corrupt settings file. Confirm 60 Hz physics and measure actual performance on device.
6. Pending QoL priorities: runtime touch verification, adjustable control placement, settings reset, safe area padding, first-run tutorial, optional vibration/audio, camera collision, slow motion, replay, and full shader/material graphics profiles. Do not present these as already implemented.

Godot runtime and Android builds have not been run for these QoL commits. Continue with actual engine validation before expanding scope. See DEVELOPMENT_PLAN.md and AGENTS.md.

## Latest easy/medium batch — source only
- Compact settings panel pauses play; per-ramp speed and airtime bests persisted separately and saved periodically, on pause and before retry. Records UI and mph conversion.
- Solid/soft control opacity, 75% or 100% internal rendering scale requested, Android back handling, explicit retry, and per-finger screen touch/drag tracking. Check actual Compatibility support, safe areas, UI touch coordinate mapping, event cancellation and duplicate mouse events on Android.
- No engine run or APK verification was performed for these changes. Current source is not a verified build.
- Next session: follow EXTREME_HANDOFF.md first, then DEVELOPMENT_PLAN.md. Protect 30% of starting usage for QA, commits, private artifact uploads and handover. Do not redo source-only QoL features without a reproducible problem.

See [Public development snapshot](docs/PUBLIC-DEVELOPMENT.md) for the development branch's board, steering, camera and test updates.
