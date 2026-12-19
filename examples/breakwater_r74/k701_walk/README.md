# K7-01 western landscaped greenway

K701GreenwayQA adds four physically closed segments along the designated western greenway, separate from K7-04, W401 staff access and W402/W404. Each has the surveyed 3.50 m clear concrete walking width, raised real kerbs, 1.2% crossfall and sloped ends within the same cut-and-fill terrain owner. Concrete joints and kerb faces reuse the site's established surveyed walkway finish. The existing WestFootwayQA scene, all 43 earlier road ribbons and stock approaches, any protected crossing, and the default game are unchanged.

| Piece | Hard survey chainage | New m |
| --- | ---: | ---: |
| GateBend | 4.25–17.50 | 13.25 |
| DistrictNorth | 74.00–97.00 | 23.00 |
| DistrictMiddle | 102.00–126.00 | 24.00 |
| DistrictSouth | 131.00–149.00 | 18.00 |

The 78.25 m total excludes all feathers. Each segment has its own two physical closure screens rather than joining the unbuilt bends or calling this a complete western path. Keep the protected K5-01 and T7-02 skate access and all walking/stunt boundaries in their surveyed locations. No furniture move or through-route activation is included.

The four isolated micro surfaces passed all 3,195 exact paving rays before the complete world replay. This keeps the fixed centreline probes independent of an 85 mm rephase of only the new pavement's internal triangle division. All final claims come from the full native bounds and emitted-cut reports.

    K701_WALK_FOOTPRINT=/tmp/k701-walk.json godot --headless --path . --script tests/k701_greenway_gate.gd
    /usr/bin/python3 tools/breakwater_qa/k701_walk_footprint.py /tmp/k701-walk.json --verify
