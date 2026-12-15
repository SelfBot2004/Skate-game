# SkateLab — physics laboratory 0.1

Original Godot 4 landscape 3D prototype for Galaxy A15 5G. Development branch: development. Import project.godot and run the main scene. No add-ons, network dependencies or external assets.

## Present in source
- Five independently selectable cosine-profile ramps: 3, 15, 35, 80, 150 metres, with flat starting platforms, continuous transitions, runout and curved kickers.
- CharacterBody3D hybrid skateboard controller with slope gravity, inertia, rolling drag, lateral traction, steering, braking, ollie, floor snap, and airborne gravity.
- Primitive visual skateboard and rider, generated geometry, chase camera and speed/airtime telemetry.
- Keyboard: W push, S brake, A/D steer, Space ollie, R respawn. Prototype on-screen buttons use Godot GUI input; simultaneous multitouch is not verified.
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
4. Switch all size/mirror combinations; check Android safe areas, readability, and simultaneous touch. Current GUI controls still require genuine multitouch implementation/verification.
5. Toggle both FPS caps, relaunch and verify every preference, test missing/corrupt settings file. Confirm 60 Hz physics and measure actual performance on device.
6. Pending QoL priorities: true multitouch, adjustable control placement/opacity, Android back handling, settings reset, safe area padding, persistent personal records, confirmation-free retry, first-run tutorial, optional vibration/audio, camera collision, slow motion, replay, and in-game graphics profiles. Do not present these as already implemented.

Godot runtime and Android builds have not been run for these QoL commits. Continue with actual engine validation before expanding scope. See DEVELOPMENT_PLAN.md and AGENTS.md.
