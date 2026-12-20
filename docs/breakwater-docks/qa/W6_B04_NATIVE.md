# W6-B04 closed middle footway

The full opt-in host passed 2,252 mounted checks for the 6.25 m by 2 m
clear footway screened in [the plan](w6-b04-plan-screen.json). The
[headless native report](w6-b04-walk-native.json) records both physical
panel closures, 80 unchanged inherited road caps, 120 unchanged road
rays, 1,470 unchanged entrance/approach/side rays, and 400 native
deck/kerb rays. The panels returned 56 physical hits. No through route,
device performance or rider certification is implied.

Replay from the repository root:
```sh
godot --headless --path . --fixed-fps 60 --disable-render-loop -s tests/w6_b04_walk_gate.gd
```
