# J23 R401 / R403 inward-capped shared pad

This is a separate Godot fixture for the actual surveyed R401/R403 meeting. It builds 128.496 m² of one native asphalt surface and 147.581 m² of formation. Its hard chainage witnesses are R401 s235.026057–246.005718 and R403 s0–6.680430, sharing some central area; all three outward approaches remain physically closed. The earlier R401 and R403 road pieces, their roads and their terminal hardware still belong to the original baseline. This fixture does not join either outside program, install traffic controls or open the surveyed J23 reserve.

The pad stays 0.50039 m away from the unchanged W402 footway, 0.574372 m from the prior R401 formation, and 0.582221 m from the separately built R403 middle approach. The uncapped north alternative extending to z130 intrudes on W402 and fails the negative-control screen. To keep the actual acute corner and the protected footway rather than create an escape gap, the north and east temporary fence runs meet at a sealed corner. The near end is guarded independently. PC42 remains held and no full turning clearance, public operation or stock rider approval is inferred.

    /usr/bin/python3 tools/breakwater_qa/j23_pad_export.py --verify
    godot --headless --path . --script tests/j23_closed_pad_gate.gd
