# J24 shared-grade throat (closed QA only)

This opt-in fixture tests one shared R401/R404 paving owner within the tight freight-drive throat. The west edge is deliberately clipped, so there is no new network mileage, through route, crossing approval, or vehicle swept-path claim. The PC46 and PC52 holds, W402 pedestrian reserve, and existing R401J24North remain intact. The default world is unchanged.

Regenerate or verify the bounded source mesh from the project root, then run the native test and exact footprint audit:

```sh
/usr/bin/python3 tools/breakwater_qa/j24_pad_export.py --verify
J24_WITNESS=/tmp/j24-witness.json godot --headless --disable-render-loop --fixed-fps 60 --path . --script res://tests/j24_closed_pad_gate.gd
/usr/bin/python3 tools/breakwater_qa/j24_pad_footprint.py /tmp/j24-witness.json --verify
```

Native source checks do not approve a stock rider, Android build, or public opening.
