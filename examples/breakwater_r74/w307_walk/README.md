# W3-07 south-quay promenade approach (closed opt-in QA fixture)

Uses the first surveyed W3-07 leg, limited to chainage 2.00–12.75 m.
It retains 2.50 m of clear jointed concrete with 160 mm moulded kerbs
each side, real collision above existing substrate, and two physical
closed panels. No neighbouring road, reserved skate line, access lane
or crossing is opened. No remaining W3-06/W3-07 legs are represented as
completed, and this is not in the default playable map.

This avoids the shared W3-06 endpoint and K3-25 overlap of the untrimmed
leg. The closest conservatively buffered surfaces are LB19 lighting,
K3-25 and W3-06, at 0.618, 0.737 and 0.750 m respectively.

```sh
/usr/bin/python3 tools/breakwater_qa/w307_walk_screen.py --verify
godot --headless --path . --script res://tests/w307_walk_gate.gd
```

The native gate checks the exact path, kerb and closed panel owners,
the height of retained substrate outside each kerb, and the closed-road
state inherited from the fixture. Accessibility approval, real-world
compliance, stock skating and device validation are out of scope.
