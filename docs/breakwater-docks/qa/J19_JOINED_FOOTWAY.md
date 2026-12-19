# J19–E05 joined footways

**This is a walk-seam and kerb-upstand check, not a new dropped crossing.** The published E05-to-J19 engineering fixture has one continuous footway on either side of the bounded seam. The retained E05 outer barrier is s27.59. The first surveyed crossing candidate on E05 is PC18 at s40.983, 13.393 m beyond that barrier and 28.733 m from the joined portal. Neither the junction nor the footway seam is a marked crossing, so a tactile panel, dashed crossing or new dropped kerb would imply access that the plan has not approved.

The QA fixture uses the actual published scene and shape owners on both sides of the joined east portal. Eleven transverse walking positions and 21 stations per side cover the main 1.76 m of the nominal 1.8 m footway (the small margins keep samples off the exact kerb/feather edge). At each position check native footway owner and rule out a second floor beneath it. Probe standing shoulder/head room and ordinary kerb heights separately from the walk grade. Cross-seam tests include positions ±8 mm on both sides and opposing chest-height rays. Both E03 barriers and the E05 far barrier remain closed.

This does not test the full distal E05 footways or movement of a rider. No road, curb, collider, board or default scene is changed by this audit. Tactile design starts when PC18 itself is engineered as a separate crossing.

    godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/j19_joined_footway_gate.gd > /tmp/j19-joined-footway.log
    /usr/bin/python3 tools/breakwater_qa/j19_joined_footway.py /tmp/j19-joined-footway.log --verify
