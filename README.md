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
