# First runtime import: Breakwater Practice (BD-04 Rev D)
The Ramp Lab's **Dock practice** button opens an opt-in playable version
of the existing BD-04 preview. It contains a 2.43 m two-way concrete
bank using pack 20's original visual and independent ride meshes, a
continuous deck seam, approach and deck spawns, and a button back to
the lab. It is not the larger R7.4 map. The existing viewer and its
placement are unchanged. The removable practice yard module sits at
Godot X=-13.5, Y=0.008, Z=-24; it does not modify the existing terrain.

## Verification
Engine: Godot 4.8 stable, Linux headless, fixed 60 Hz. Import using
godot --headless --editor --import --quit, then run:
- tests/bd04_practice_gate.gd: both directions via the real rider,
  17 ray probes, no centre-deck airborne frames, brake, retry, and menu
  buttons in both directions.
- tests/public_breakwater_asset_gate.gd: existing scene and referenced
  port props load, 20 map components.
- godot --headless --fixed-fps 60 -- --qa: all five Ramp Lab fixtures
  (3, 15, 35, 80, 150 m) report passed.
Use godot --headless --fixed-fps 60 --script for the named test scripts.

An initial run found a crane support at the far exit. The bank was moved
west and the route and clearance were checked again, without moving the
crane or removing road geometry. This is a desktop engine test, not an
APK, a Galaxy A15 performance test, or a visual acceptance pass.
Do not merge this placement into the R7.4 masterplan by coordinates alone;
it is a different plan and requires a verified transform.
