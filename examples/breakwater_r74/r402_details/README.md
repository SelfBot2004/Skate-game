# R402 rail-terminal service road: ordinary street detail

Open `BreakwaterR402DetailsQA.tscn` directly. The existing capped test
formation is retained. Four hand-placed details: a narrow overbanded utility
trench repair, a modelled iron gully face at the kerb, a rectangular telecom
duct cover on the permanent footway, and one irregular rough asphalt
pothole repair in the lane. The grating is a visual face, not an open
collision hole or a claim of hydraulic performance. The lid and patches
stay visually flush and do not consume walkable width.

R7.2 calls R402 an unmarked service road: no centreline, crossing paint,
traffic authorisation or new signage is added. The fixture does not touch
J22, PC36, PC40, either end barrier, board physics, stock build or default
scene. The existing native floor continues under these visual details.

From repository root after importing in Godot:

```sh
/usr/bin/python3 tools/breakwater_qa/r402_surface_details_plan.py --verify
godot --headless --path . --script tests/r402_surface_details_gate.gd
```
