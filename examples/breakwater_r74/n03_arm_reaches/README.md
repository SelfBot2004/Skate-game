# N03, two closed-arm reaches

Opt-in fixture only. The unmodified dual-footway/full 7.3 m asphalt section
continues to s41.50 instead of s42.00 (Arm 1), and to s425.25 instead of
s429.00 (Arm 5). This is 4.25 m of unique hard road by the ff940d1 ledger,
not a new route or a crossing opening. Neither far terminal is modified.
Both moved starts use the original physical closure; all other eight ends
are retained. J08's surveyed hold ends at s423.939; Arm 5's new formation
starts at s424.00. Arm 1's new feather ends at the station boundary
s40.25 of the independently staged s31–39 pilot. This scene does not
combine or open either preview. It does not stage or replay P03.

From repo root:

```sh
N03_ARM_REACHES_FOOTPRINT=/tmp/n03-arm-reaches-footprint.json godot --headless --disable-render-loop --fixed-fps 60 --path . --script res://tests/n03_arm_reaches_gate.gd
/usr/bin/python3 tools/breakwater_qa/n03_arm_reaches_footprint.py /tmp/n03-arm-reaches-footprint.json
```

The native gate compares exterior floor columns and other collider topology
against the original opt-in scene. It checks continuous asphalt/footway
collision, no duplicate floors and two-direction physical cap rays.
Neither check approves stock rider handling, visual appearance or Android.
