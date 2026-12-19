# W401 rail terminal closed staff walk

The W401StaffPathQA scene adds a separated western rail staff approach, s12.75–35.25, 22.50 m of new hard concrete excluding the one-metre end feathers. It follows the surveyed diagonal between the rail-shed gable and the later circulation crossing without entering either held end. Two staff-only physical screens remain in place. Width is 2.50 m clear between real 125 mm kerbs; pavement has the same scanned concrete and saw-cut finish as the west footway preview. This is not an open rail path, vehicular route, or public crossing.

The unchanged first WestFootwayQA host remains the source of 111.25 m of other pavement and the 645 m of prior roads; no road or path from that host is extended in place. Compare actual cut and terminal footprints against retained K7-04 skate access, WT5-02, R402, PC40 and other nearby reservations. The separate W402/W403 follow-up is not mounted here and is geographically distinct.

    WEST_STAFF_FOOTPRINT=/tmp/w401-staff.json godot --headless --path . --script tests/w401_staff_path_gate.gd
    /usr/bin/python3 tools/breakwater_qa/w401_staff_footprint.py /tmp/w401-staff.json --verify

The W401 interior concrete cross-division is rephased by 85 mm to correct a reproducible zero-radius ray miss at s26.923529/u0. The higher-width perimeter, macro cut, grade, existing screens and fixed test station are unchanged.
