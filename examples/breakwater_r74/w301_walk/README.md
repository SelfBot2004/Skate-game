# W3-01 gate to campus: two closed interiors

The original W3-01 geometry has two independently capped pieces here:
15.25 m along its first diagonal, and 4.50 m at the start of its eastward
leg beyond the unbuilt bend. They follow plan chainage 27.75–43.00 m and
46.640872965–51.140872965 m. Both have a 2.5 m clear jointed concrete deck
and 0.16 m physical kerbs on each side. No new continuous access route
or pedestrian crossing is open.

The separate K3-01 geometry is screened as a protected reservation (not
exempted or rebuilt). OGR/GDAL checks all 902 surveyed reservations.
Minimum clearance is 0.481639 m to CV06 for the diagonal and 0.428624 m to
K3-01 for the east piece; at least 9.592355 m to PC01, 13.897650 m to
PC28, and 14.040022 m to N05. The untrimmed legs are negative controls.

The opt-in scene uses the original N08 district native terrain and its 80
road holds. It adds deck, kerbs and four temporary local end barriers
only after seeing that host. Native QA compares old cap footprints and
approach/exterior rays before and after mounting, checks actual pavement
and kerb ownership, and tests each end barrier from both directions.

From the imported project with pinned Godot 4.8.6b1d9928d:

```sh
/usr/bin/python3 tools/breakwater_qa/w301_walk_screen.py --verify
godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/w301_walk_gate.gd
```

This is closed geometry evidence only. It is not stock-rider, opening,
rendered quality or Android performance approval.
