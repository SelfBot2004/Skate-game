# W3-02 campus to welfare: closed footway interiors

This opt-in fixture mounts two original centreline sections at Z 25 m:
world X −183.0 to −176.0 (7 m) and −168.5 to −157.5 (11 m). Both have
2.5 m clear width plus a physical 0.16 m kerb on each side. No intervening
walk, existing road connection or crossing is opened. These short,
physically capped sections are not a continuous campus-to-welfare route.

The line shares planning space with pedestrian-priority K3-02. Build one
native surface per strip, never a second K3-02 mesh. The route edge at the
K3-02 bend and the approaches to the existing T24/K5-10 reservations remain
unbuilt. The untrimmed straight leg is a deliberate negative control.

The OGR/GDAL screen reads the R7.1/R7.2/R7.4 survey and reservation data,
checks containment in the matching stretch of K3-02 and verifies at least
0.40 m clearance from unrelated reserve geometry. Native Godot attaches
the established jointed concrete deck, closed ends and kerb collider only
when original macro height, substrate ownership and all 80 road holds
match. No add-on is a game/runtime dependency.

Open `examples/breakwater_r74/w302_walk/W302CampusWelfareWalkQA.tscn`
for the review fixture. With the project imported, run the scoped gates:

```sh
/usr/bin/python3 tools/breakwater_qa/w302_walk_screen.py --verify
godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/w302_walk_gate.gd
```

Native geometry and barrier evidence, not stock-rider, opening, rendered,
or Android device approval.
