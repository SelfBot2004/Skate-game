# K7-04 Rail heritage viewing walk

K704HeritageWalkQA is an opt-in native cut on the already verified western footway host, with one macro ground owner. The 3.50 m clear heritage route remains physically held at both ends of all four sections. Standard scanned concrete, modelled kerbs and sloped margins match the existing western hardscape; no rail access, building threshold, road, crossing or normal playable entry has changed.

| Closed path | Hard chainage | Extra |
| --- | ---: | ---: |
| Rail North | 18.00–36.50 m | 18.50 m |
| Rail Lookout | 42.00–57.00 m | 15.00 m |
| Rail Quiet Side | 62.50–80.00 m | 17.50 m |
| Rail South | 86.00–102.50 m | 16.50 m |

Hard total 67.50 m, not including end feathers. No movement of live furniture, crossing reservations or W401. The original proposed Lookout/Quiet Side portions nearly touched after their end feathers wrapped around the survey turn. Taking 0.50 m off each affected end retains Independent clearance without moving or shrinking the surrounding guards. The work screens reflect viewing-walk closure. This isn't a complete end-to-end public route.

The 85 mm phase is an interior concrete triangulation detail; spine grades, width, clearances, and exact centreline test samples are unchanged. An isolated micro test verifies paving support at every intended crosswise native probe before the complete Godot scene checks intact road controls, the older paths, physical kerbs, and all 16 footway screens. The footprint verifier checks the emitted cut and cap shapes after the world replay.

    K704_WALK_FOOTPRINT=/tmp/k704-walk.json godot --headless --path . --script tests/k704_heritage_walk_gate.gd
    /usr/bin/python3 tools/breakwater_qa/k704_walk_footprint.py /tmp/k704-walk.json --verify
