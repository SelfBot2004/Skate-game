# N04: closed gap beside Y05

`BreakwaterR74N04Y05JoinTrialQA.tscn` uses one native road window from s17
to s65. **Only s26–35 (9.00 m) is new.** The old two stock preview windows,
the default map and all existing terminal/junction holds remain unchanged
in their original scenes. In this separate fixture, only the two inside
temporary panels are replaced by the continuous road. VA-Y04 remains
outside the joined extent. The south and north independent approaches
after this work remain physically capped.

The 7.0 m asphalt, raised kerbs and west-side 1.8 m footway are retained.
An eased maximum 0.90 m lateral offset avoids the existing Y05 skate
strip. It is zero through the far terminals; the pin and heading
returns exactly match the original outer road at s17.18 and s64.82.
The adjusted east-side edge pinches to a **service shoulder**, not
a new accessible footway. The separate s76–110 and s139–165
cut/collision arrays are unchanged.

Godot-emitted polygons were compared against 851 mapped guards, with the
old installed footprints subtracted only for the new-ground reading.
The new footprint is 0.473778 m clear of Y05 and 1.232736 m clear of the
PC30 buffer. The whole joined formation is 1.053086 m clear of VA-Y04.
This is not road-opening, drainage, traffic or pedestrian approval.

Reproduce the tests from the repository root after importing assets:

```sh
N04_Y05_NATIVE_POLYGONS=/tmp/n04-cuts.json godot --headless --path . \
  --disable-render-loop --fixed-fps 60 -s tests/n04_y05_join_native_gate.gd
/usr/bin/python3 tools/breakwater_qa/n04_y05_join_footprint.py /tmp/n04-cuts.json
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74N04Y05JoinTrialQA.tscn \
  n04_center_at n04_right_at N04Y05JoinCarriageway/Collision n04_terminal_guard \
  17 65 3.5 --spot --full-span-time --unbraked-hold
```

The full native scene passed 6,649 checks with six exact outer panels still
in place. All 2,196 carriageway columns hit the continuous road with no
second floor and at most 0.11663 mm grade discrepancy. The former two
internal gate positions were clear within the new scene. The native-loaded
fixture and isolated collision generator emitted identical polygon witnesses.

The independent unmodified stock rider reached all 30 scripted goals;
six out of six unbraked stops reached the intended barrier. Only 11 of
30 trials passed strict floor-contact QA: 77 contact-state losses were
recorded, 13 inside s26–35. The closed preview is **not ride-ready**.
