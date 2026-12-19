# B08 frontage footway (closed local QA)

Open `W6B08PavementQA.tscn` to inspect a 25.50 m section of **W6-B08** along the exact surveyed straight axis (x −140.0 to −114.5, z 308). Jointed concrete and physical kerbs sit on existing ground. Clear paving is 2.00 m, with a 0.16 m kerb on each side and 1.2% crossfall. No additional terrain owner replaces the macro ground, and no existing route or cap is edited.

The western end stops before the registered PC24 hold and the K3/K5 stunt reservations; the eastern end stops before ACC-B08. The longer outline failed the plan screen. B08, N12, and the waterfront crossing are not connected by this fixture. It is neither a full pedestrian route nor code/accessibility approval or a device/stock-rider result. Quantities count as local pavement only, not carriageway.

Reproduce from repository root:
```sh
/usr/bin/python3 tools/breakwater_qa/w6_b08_pavement_screen.py
godot --headless --path . --script tests/w6_b08_pavement_gate.gd
godot --headless --path . --script tests/w6_b14_pavement_gate.gd
```
