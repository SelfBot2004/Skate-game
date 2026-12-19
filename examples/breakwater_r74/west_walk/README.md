# Western 2.5 m closed footways — W402 / W404

This is the WestFootwayQA opt-in native preview on the exact 645 m reserve companion. It realizes only these surveyed path fragments. Both route reservations, the earlier road and stunt/access collision, and all crossings and terminal holds remain intact. The normal game and all earlier fixture entry points are unchanged.

| Plan path | Hard chainage | Hard pavement |
| --- | ---: | ---: |
| W402 lower | 10.00–20.75 m | 10.75 m |
| W402 middle | 29.00–63.75 m | 34.75 m |
| W404 east arm | 112.00–150.75 m | 38.75 m |
| W404 west arm | 159.00–186.00 m | 27.00 m |

The 111.25 m total excludes the 1 m end feathers. All four have 2.5 m clear real concrete before the 125 mm modelled kerbs on either side, approximately 85 mm raised centre datum, and 1.2% formed crossfall. The shoulders feather to the stock macro height; the cut replaces the corresponding macro surface rather than stacking colliders. Pedestrian work screens close each of the eight ends.

The plan verification includes separate 8 m junction and 6 m crossing buffers, protects adjacent W403, K5 and access envelopes, and compares exact native footway/cap polygons against the exported exact neighboring road cuts and terminal caps. A native replay checks full width, kerb face collision, exterior macro seam, absence of double floors, all 43 existing batch-road witnesses and all eight new physical closures. The segments are not a claim of continuous end-to-end W402/W404 or of a playable opening.

    WEST_WALK_FOOTPRINT=/tmp/west-walk.json godot --headless --path . --script tests/west_footway_gate.gd
    /usr/bin/python3 tools/breakwater_qa/west_footway_footprints.py /tmp/west-walk.json --verify
