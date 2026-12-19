# J07 closed N02 half approach

Open `BreakwaterJ07HalfApproachQA.tscn` directly in Godot. The scene is an
opt-in grade fixture, not the game startup scene. It adds 15.75 metres of
one-sided constructed asphalt, upstand kerb and a 1.80 m footway at N02
s358.25–374.00. It is the pending approach to J07, not the bend itself.
Temporary guards span both ends. The prior capped pieces stay in scene.

The cut has one terrain owner. Its edge feathers back into the surveyed
base, and its shoulders preserve the adjacent skate, pedestrian and future
crossing space. The previous and next formations remain 0.50 m and 1.50 m
away. One sheet of tarmac through the junction is not an option without
co-design: the nominal bend conflicts with PC03, PC35, W3-10, K3-20/K3-07/
K3-06 and the nearby E05 alignment. Those routes and reserves stay held.

This is a bounded native surface and guard proof, not road network coverage
and not new open or counted road mileage. It says nothing about traffic
sightlines, vehicle swept paths, stock rider acceptance or Android output.

From the repository root after a Godot import:

```sh
/usr/bin/python3 tools/breakwater_qa/j07_half_approach_plan.py --verify
godot --headless --path . --script tests/j07_half_approach_gate.gd
```
