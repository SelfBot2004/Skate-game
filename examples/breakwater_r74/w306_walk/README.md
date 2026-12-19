# W3-06 ship-out approach (closed opt-in QA fixture)

A separately mounted 6.75 m portion of the final surveyed W3-06 leg,
chainage 140.50–147.25 m. The clear jointed-concrete deck is 2.50 m
wide with 160 mm moulded kerbs, a solid raised structure founded on
the original macro floor, and physical panels at both trimmed ends.

This does not connect to W3-07 or K3-24/K3-26. The independent CAD
check retains 0.771 m to W3-07 and 0.782 m to each skate reservation;
PC26 and PC30 remain outside this fixture at over 17 m and 131 m.
The untrimmed leg is not approved. No route, junction, default scene,
road physics or shipping access is changed.

```sh
/usr/bin/python3 tools/breakwater_qa/w306_walk_screen.py --verify
godot --headless --path . --script res://tests/w306_walk_gate.gd
```

The gate checks native surface and kerb ownership, outside substrate,
the two real panels and the inherited closed-road inventory.
Accessibility approval, stock riding and device tests are not claimed.
