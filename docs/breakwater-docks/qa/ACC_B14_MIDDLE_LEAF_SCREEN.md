# ACC-B14 closed approach reservation and native test

GDAL verifies a 25.50 m straight, independently capped section within the
31 m freight-office entrance survey. Use only stations s0.50–26.00,
2.00 m clear plus 0.16 m kerbs on either side. Both the B14 threshold
and PC49 reserve remain 0.50 m clear of the emitted deck footprint.
This is not an entrance or crossing opening.

The full [native gate](acc-b14-walk-native.json) passed 2,300 checks
with 80 existing road cap footprints, 120 unchanged road samples and
284 unchanged outside/approach/deck controls,
including 72 actual pre-existing W6-B14 deck hits. The new closed deck
provided 1632 support rays and both physical panels returned
56 hits. Neither route end was opened.

From repository root:
```sh
/usr/bin/python3 tools/breakwater_qa/acc_b14_walk_screen.py | cmp - docs/breakwater-docks/qa/acc-b14-walk-screen.json
godot --headless --path . --fixed-fps 60 --disable-render-loop -s tests/acc_b14_walk_gate.gd
```
