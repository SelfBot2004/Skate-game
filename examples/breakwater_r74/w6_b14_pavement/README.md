# B14 / N08 pedestrian strip | closed native QA

This opt-in piece realizes the east-side part of reserved W6-B14, between world z236.50 and z253.00. The smooth two-dogleg replacement stays within 0.266 m of the planned path axis, avoiding the self-intersection of an unsmoothed offset. It adds 17.023 m of walkable concrete, 2.00 m clear between two modelled 160 mm kerbs, with staggered 600 mm slab joints and 1.20% crossfall. The visible pavement sits approximately 120 mm above the local stock terrain and is a distinct solid: top faces, solid kerb-side faces, and end faces. It is not a same-height decal and does not remove any existing collision.

The path requires real support from the same native macro terrain; it fails closed if the terrain underneath is not found or if local surveyed terrain exceeds 5% longitudinal grade. No extra road or crosswalk surface is built. It is not the B14 door threshold and does not connect across N08. The full near-route guard still preserves the N08 physical road formation (0.510 m), PC49's six-metre buffer (0.638 m), lamp L-N08-04 (0.649 m) and T28 access (0.700 m). The larger untrimmed path fails the PC49 guard and is not built. Everything, including obsolete road caps where applicable, remains unchanged in the baseline and first-party playable maps.

    /usr/bin/python3 tools/breakwater_qa/w6_b14_pavement_screen.py --verify
    godot --headless --path . --script tests/w6_b14_pavement_gate.gd
