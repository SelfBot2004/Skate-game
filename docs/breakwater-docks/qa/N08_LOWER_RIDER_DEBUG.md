# N08 J06 bounded stock timing observation

The exact stock matrix's 4.82m/s center-lane case is replayed from the same start pose and heading for each direction. The lower-direction case starts at s62.25 and the matched higher-direction control at s23.75. Both use the original throttle/steer, wheel probes, stop margin, held preview, gravity and collision. The observer only records state around each failed is_on_floor flag and performs no rider/controller writes.

    godot --headless --path . --script tests/n08_lower_rider_debug.gd -- res://examples/breakwater_r74/n08_j06/N08J06HeldApproachQA.tscn N08J06 >/tmp/n08-j06-debug.log 2>&1
    python3 tools/breakwater_qa/n08_rider_windows.py /tmp/n08-j06-debug.log

Capture is immediately before and after the existing step (physics frame plus process frame). This is not direct observation of the internals of move_and_slide and native ray/capsule support does not establish stock rider floor acceptance. Keep the original tests and thresholds.

Observed: six isolated lower-direction floor flags, none in the matched reverse control. All six entered with positive vertical velocity (+4.764 to +7.668mm/s) and left with positive vertical velocity, had zero slide contacts, and recovered native floor state on the next trace frame. Throttle was zero or +0.13 on every flagged tick. The independent 3mm sweep still hit the same asphalt within 0.844–0.879mm. Several flags fall near chainage areas seen in the original 30-case run, but exact ticks and count differ (original centre case four, narrow sequence six). This confirms an observed state and direction-dependent strict failure, not that upward velocity alone caused it or that stock handling is stable.
