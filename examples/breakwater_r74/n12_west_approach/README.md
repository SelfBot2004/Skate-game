# N12 west access, capped preview

Preserves the existing N12 s16.75–39.50 pavement and extends the same 6m carriageway/kerbs to s11.25, 5.50 unique new metres if the native verification passes. The positive-side pavement narrows to an 0.18m maintenance shelf near the new terminal and blends back to the existing footway by s16.75. There is no continuous new accessible footway through the pinch. J09/N03, W6-B08, B08 access, PC24 and both ends of the separate eastern N12 section remain held. No sign, asset or lamp is moved.

Use N12WestApproachQA.tscn. Verify:

    /usr/bin/python3 tools/breakwater_qa/n12_west_approach_screen.py
    godot --headless --path . --script tests/n12_west_approach_gate.gd

Separate route remainder: N07's coupled J14/PC07 and ACC-B05/W6-B05 constraints remain; N08's PC24 and stunt/site reservations remain; N10 and N11 enter P01/P02 and require an independently designed parking-apron surface/owner, not a narrowed nominal ribbon. The unfilled N12 centre crosses the reserved B08 entrance/connection, and the east end reaches N03 and existing lighting, so no mileage is booked there.
