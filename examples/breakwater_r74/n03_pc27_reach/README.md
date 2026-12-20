# N03 Arm 5 approach to PC27 (closed QA)

**Held candidate only. No road ledger credit, route opening or Android release.**

This opt-in preview stages an extension of the existing 7.30 m N03 Arm 5 asphalt **4.75 m**
on the unshifted line from s496.00 to s500.75. The s425.25–496.00 hard mesh
is copied exactly from the earlier preview. It retains the original crown
and uses a compact verge only in the new work so it does not encroach on
K3-25, W3-07 or the lamp. The new outer feather ends at s502.00, before
PC27's reserved crossing; there is no connected footway or crossing cut.

The terminal barrier is fitted to the new 8.96 m formation, with nine
other caps untouched. Default gameplay, the plan registers and rider
controls are not changed. Physical caps remain in place regardless of
stock rider results. This is not a released route or Android performance
approval.

Use pinned Godot 4.8.stable.official.6b1d9928d, fixed 60 FPS:

    godot --headless --disable-render-loop --fixed-fps 60 --path . \
      -s tests/n03_pc27_reach_export.gd > /tmp/n03-pc27-cuts.log
    /usr/bin/python3 tools/breakwater_qa/n03_pc27_reach_footprint.py /tmp/n03-pc27-cuts.log
    godot --headless --disable-render-loop --fixed-fps 60 --path . \
      -s tests/n03_pc27_reach_gate.gd
    godot --headless --disable-render-loop --fixed-fps 60 --path . \
      -s tests/breakwater_r74_network_road_holds_gate.gd -- \
      res://examples/breakwater_r74/n03_pc27_reach/N03PC27ReachQA.tscn
    env -u E03_CONTACT_QA godot --headless --disable-render-loop --fixed-fps 60 --path . \
      -s tests/breakwater_r74_e02_native_ride.gd -- \
      res://examples/breakwater_r74/n03_pc27_reach/N03PC27ReachQA.tscn \
      n03_center_at n03_right_at N03Arm5Carriageway/Collision n03_terminal_guard \
      425.25 500.75 3.65 --unbraked-hold


## Verification at this checkpoint

The exact exported cut and projected barrier passed OGR screening against 854
protected footprints. Prior hard triangles through s496 were exact. The
mounted native cap gate passed all 1,210 assertions, including 870 panel rays
and 260 swept capsule stops. The broad before/after native floor comparison
timed out after 400 seconds without an evidence marker and is not passed.

The unchanged stock controller ran all 48 trials. **22 passed strictly.**
All ten physical terminal rays passed; the strict suite exited 1 on native
contact/ride assertions. No physics, stock thresholds, surveyed width or access
rules were changed. Keep both ends physically held and count zero new metres
until the full native geometry gate passes. See the OGR, cap and stock receipts
in the QA evidence directory.
