# K3-24 held survey interior

This opt-in specimen adds the straight K3-24 section at surveyed stations 26.50–38.25 m.
The clear walk is 3.50 m wide and has 0.16 m kerbs on both sides. The GDAL/OGR screen
checked 902 protected footprints and measured 3.217395 m minimum separation, to B08.
The deck footprint is 44.885 m²; both 3.82 m-wide physical panels remain installed
at s26.72 and s38.03.

The specimen uses the existing grade-following walk builder with an overridden clear
width; previous users retain the original 2 m default. It does not cut the macro floor,
change the default scene or release a route, junction or crossing. Rider traversal,
rendering and Android performance are outside this gate.

The mounted Godot 4.8 gate passed 1,230 checks: 752 deck/kerb rays, 56 two-way
cap hits, 96 identical outside/approach contacts, 120 unchanged carriageway rays,
and all 80 original hold footprints. Maximum deck profile error was 0.005862 mm
and maximum longitudinal grade was 0.506118%.

Reproduce from the project root:

```sh
/usr/bin/python3 tools/breakwater_qa/k324_walk_screen.py
godot --headless --path . --fixed-fps 60 --disable-render-loop -s tests/k324_walk_gate.gd
```
