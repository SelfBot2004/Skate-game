# N08 west-shift approach | closed native QA

This opt-in extension of the 627.25 m follow-up preview (the separate 17.75 m reserve companion is not mounted or counted here) stages 29.25 m of new N08 asphalt, hard s122.25–151.50 m. It moves only this new axis 0.74 m west of its surveyed centreline, retaining the survey grade profile and full 7.0 m asphalt, south-running west-side 1.8 m walk, 0.18 m east maintenance shoulder, kerbs and 1.25 m end feathers. This is not a join: it leaves 0.50 m between its formation and earlier outer formation, and its west walk ends at physical terminal holds. A future longitudinal pedestrian/road taper must tie these ends with a separate ownership and swept-path test. PC24, PC49 and all land-use/stunt/footway reservations remain in place.

A conventional section intersects K3-22/K3-23/K5-12. The shifted formation clears them by at least 0.42765 m, and the existing PC24 crossing buffer by 2.24946 m. All existing built lights remain unchanged. The R7.1 L-N08-05 is an unbuilt concept point whose description directs a move to a furniture strip. The original (-157, 283.99) would overlap this formation by 1.325 m² at the full 0.65 m concept radius; the one local fixture variant moves it to (-158.925, 283.99) where its full concept footprint clears the formation and H07/Y03 by 0.425 m each. The kit is the project's existing solid road lamp. It is ground-mounted on the retained macro floor, with a high arm aimed toward the road. Neither the masterplan coordinate nor any live scene is edited.

    /usr/bin/python3 tools/breakwater_qa/n08_west_shift_screen.py --verify
    godot --headless --path . --script tests/n08_west_shift_approach_gate.gd
    godot --headless --path . --script tests/breakwater_r74_road_batch_holds_gate.gd -- res://examples/breakwater_r74/n08_west_shift/N08WestShiftApproachQA.tscn
    godot --headless --path . --script tests/breakwater_r74_road_batch_stock.gd -- res://examples/breakwater_r74/n08_west_shift/N08WestShiftApproachQA.tscn N08WestShiftApproach

## Alternative: one continuous 58 m, two outer holds

N08ContinuousWestShiftQA replaces only the earlier opt-in N08 row (s93.50–119.25 m) in its own manifest. Do not add the metres of these two alternative scenes together. This variant provides 58.00 m continuous s93.50–151.50 m, **32.25 m new** over the 25.75 m previously staged. The west shift is zero through s104, reaches 0.74 m by s119 with a smooth position/slope/curvature taper, and retains the surveyed grade. Its 1.8 m west footway is now continuous to the two retained outer holds; the prior interior cap no longer exists in this variant. The design screen preserves W6-B14 by 0.67 m and the unchanged K3/K5 protections by at least 0.42765 m. Minimum measured plan curvature radius is 52.80 m, maximum added bearing deflection 5.29 degrees and maximum raw survey grade 0.18%. Crossings and junctions stay held; no linkage to the remainder of N08 or gameplay entry.

    /usr/bin/python3 tools/breakwater_qa/n08_west_shift_screen.py --continuous --verify
    godot --headless --path . --script tests/n08_west_shift_approach_gate.gd -- continuous
    godot --headless --path . --script tests/breakwater_r74_road_batch_holds_gate.gd -- res://examples/breakwater_r74/n08_west_shift/N08ContinuousWestShiftQA.tscn
    godot --headless --path . --script tests/breakwater_r74_road_batch_stock.gd -- res://examples/breakwater_r74/n08_west_shift/N08ContinuousWestShiftQA.tscn N08WestShiftApproach

The continuous stock check remains 3/4 strict, with exact 2/2 outer guard stops and both coast runs passing. Its one lower-direction floor flag occurred on the exact terminal guard contact tick; the measured 3 mm capsule query still found the new carriageway at 1.043 mm travel and no wheel ray missed. This does not approve a playable opening or change the stock check.
