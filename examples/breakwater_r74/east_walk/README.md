# East district protected footways

This separately opened native preview follows the exact R7.1 alignments.
It adds 95.75 m of continuous **paving within four capped sectors**, not a
through-route or road change.

| Survey reservation | Paved hard chainage | Clear width | Length |
| --- | --- | --- | --- |
| K3-04 west | 57.75–91.25 m | 3.50 m | 33.50 m |
| K3-04 middle | 103.00–133.50 m | 3.50 m | 30.50 m |
| K3-04 east | 153.00–162.75 m | 3.50 m | 9.75 m |
| W6-B20 protected frontage | 6.00–28.00 m | 2.00 m | 22.00 m |

All three K3-04 sectors are on the negative-Z side of E01. W6-B20 is
on the opposite side, with a separate alignment. Modeling adds a
125 mm kerb beyond each usable edge, outer batter and grade tie-ins,
and reuses the concrete material already in E01 rather than creating
any assets with new redistribution terms. The terrain is cut along
the actual footway strip by the existing single macro terrain owner;
there is no double collision surface beneath the paving. Pavement
has a 1.2% crossfall and a terrain-following longitudinal grade.
The one-metre terminal terrain blends are excluded from paved
chainage. Eight solid works panels cap the paving while RT02/RT04/RT05
access, PC06, PC32, and building approaches stay as published. No
permanent crossing, accessibility, drainage, street traffic or rider
approval is claimed.

In Godot, open `res://examples/breakwater_r74/east_walk/EastFootwayQA.tscn`.
The original game and its prior road/QA previews are not changed.

```sh
godot --headless --editor --import
EAST_WALK_FOOTPRINT=/tmp/east-walk-native.json \
  godot --headless -s tests/east_footway_gate.gd
/usr/bin/python3 tools/breakwater_qa/east_footway_footprints.py \
  /tmp/east-walk-native.json /tmp/east-pass4.json \
  /tmp/e01-flush-native.json /tmp/east-followup.json /tmp/east-existing-e02.json
```

The footprint-verifier inputs are the exact prior native witness exports
from the East batch, East follow-up and E01 flush preview README files.
These record earlier pavement, caps and visual asset bounding boxes.
