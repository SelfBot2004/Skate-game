# Live ramp-support smoke test

From the public Godot 4.8 project root:

```sh
godot --headless --editor --import --quit
godot --headless --fixed-fps 60 --script tests/public_ramp_collision_gate.gd
```

The test starts the real main scene and casts 1,050 downward physics rays along
three riding tracks across all five built ramps. It covers their platforms,
downhill transitions, flat runouts and kicker faces, including surface seams.
It excludes the world ground so a missing ramp surface cannot be masked by a
coplanar ground hit. One JSON result reports probe count and worst vertical
error; any missing, misaligned or incorrectly facing support fails the command.

This is a static collision test, not a completed trick, solid-side test, or
Android performance benchmark. It does not run or replace the legacy `--qa`
sweep, change gameplay, or collect device diagnostics.
