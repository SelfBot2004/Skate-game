# J19 three-arm opt-in construction trial

Open **BreakwaterJ19ThreeArmQA.tscn** in Godot. The preview connects E03 West, E03 Mid and E05 through the designed J19 shared grade. A dedicated local terrain owner carries the published north and east prototype forward and adds the existing E03 Mid hard section s89.50–123.25 without re-counting it. The shared grade replaces only the old inner E03 Mid feather at s88.25–89.50, and its road and footway returns meet the native old section elevations at the seam.

This is an engineering fixture, not a release route or a public highway connection. The construction stops remain at the outer E03 West, E03 Mid and E05 terminals, with no crossing or skate corridor reclassification. The old north-only and east-only preview, stock rider, and default game remain unchanged. The +9.10 m² of additional hard grade-pad area mostly reworks previously formed end feather; no new route metres are added to the handoff ledger. Geometry/ownership and guard interception checks do not prove vehicle sweeps, rider performance, drainage, or Android.

    /usr/bin/python3 tools/breakwater_qa/j19_surface_export.py --south-join --verify
    godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/j19_three_arm_gate.gd
