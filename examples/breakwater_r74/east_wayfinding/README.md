# East closed route rehearsal wayfinding

Mount EastClosedWayfinding.tscn as a direct identity child of
EastClosedRoadLinksQA (or a derivative retaining its E01 join and cap).
EastClosedRoadWayfindingQA.tscn is a standalone demonstration.

Two direction-facing signs, at E01 s142 and s166, orient a human tester
from Customs toward East Quay and warn that the far barrier is closed.
They sit 8.50 m off the reference axis using its verified tangent; posts
only spawn on untouched macro support. These are small native meshes
and world-space text, with no rigid body, collision shape, interactive
area, countdown or control route. The panels do not show any E02 link
or imply a live exit.

Run from the repository root:

    godot --headless --path . --script res://tests/east_closed_wayfinding_gate.gd
    /usr/bin/python3 tools/breakwater_qa/east_closed_wayfinding_plan.py

The native gate checks existing collision bit-for-bit and approach
visibility by sightline rays, not a claimed rendering or rider/device
pass. Only the opt-in scene/mount is changed. This is not a shipping
asset approval or gameplay opening.
