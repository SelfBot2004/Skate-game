# N07 B05 link (optional closed scene)

The existing N07 ribbons s16.25–72.00 and s78.25–101.50 are joined across the 6.25m intervening gap only. No previous metres are counted again. A smooth local centre offset of up to 0.95m east between s65 and s85.5 gives the transit-shed entrance its independent western easement. This intentionally reprofiles a bounded part of the two already tested ribbons while retaining the surveyed vertical grade and 6m asphalt width. The western maintenance edge is narrowed locally and the existing southern east-side footway tapers in, without calling the western road shoulder a pedestrian route.

The straight unshifted join cuts across W6-B05 and is rejected. This isolated geometry retains the two actual outer stop planes and removes only the two interior **preview** separators. PC07 and J14 are outside the run and remain held. It does not implement a B05 pedestrian crossing, mark a crossing, open a doorway, or assert stock-rider/accessibility, real-life swept vehicle path, or Android approval. Existing scenes and the default game are unchanged.

    /usr/bin/python3 tools/breakwater_qa/n07_b05_link_plan.py
    godot --headless --path . --script tests/n07_b05_link_native.gd
