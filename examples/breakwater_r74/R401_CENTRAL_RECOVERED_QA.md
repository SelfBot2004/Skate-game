# CP22: capped R401 Central
The optional preview inherits CP22's N04 QA scene and uses its only terrain owner.
Hard paving spans s220.25–231.75 m for 11.5 m of 7.3 m carriageway with two
1.8 m paths. The formed corridor runs s219–233 m with 1.25 m feathers.
Road profile, crown, kerbs, collateral pavement and layer-1 transverse caps
come from surveyed plan data and existing road standards. No junction,
crossing, traffic flow, route, menu, or default spawn change is authorized.

## Reproduce
    R401_NATIVE_FOOTPRINT=/tmp/r401-native.json godot --headless --path . --script res://tests/r401_central_recovered_gate.gd
    /usr/bin/python3 tools/breakwater_qa/r401_central_recovered_footprint.py /tmp/r401-native.json docs/breakwater-docks/R7.1

Godot 4.8 headless: 14,922 checks, zero failures. All 640 earlier collision
shape signatures retained; 7,896 exterior columns ≤0.00191 mm drift; 2,115
new floor rays ≤1.3211 mm from analytic grade with each hit peeled to rule out
overlaid native substrate; 36 bidirectional cap impacts. One macro collider.
GIS from emitted collider coordinates (not a regenerated centreline):
175.282712 m² formation and 83.950896 m² asphalt; zero area overlap across
254 checked reservation footprints. Distance from formation/caps is ≥1.6214 m
from K5-03, ≥1.9143 m from K5-04, ≥6.2435 m from R403, ≥0.9618 m from the
PC41 six-metre buffered crossing and ≥1.8943 m from the J23 eight-metre hold.
No re-opening or qualification for stock-rider, real-device, or visual tests.
