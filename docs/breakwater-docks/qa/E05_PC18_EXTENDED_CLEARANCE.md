# E05/PC18 full kerb-grade clearance screen

Extending the plan from s44.233 to s48.505 to fit both authored kerb
recoveries adds a 52.203840 m² formation envelope (not credited road).
Of 774 surveyed guards, the only newly affected reserve is K3-07:
0.077039 m² overlaps the outer formation, with 2.086198 m to the asphalt
and at least 1.943090 m to the two full kerb strips. This is an outer
formation conflict, not an asphalt or dropped-kerb conflict. Preserve
K3-07 and design the outer shoulder/feather to clear it before mounting;
the full-width symmetric formation is not admissible as drawn.

The added taper overlaps 5.315678 m² of K3-18 reserve and 37.561146 m²
of PC18:1. Both complete kerb taper strips occupy PC18, including the
flush openings. X71-018 has existing overlap of 2.266156 m² with the
asphalt, unchanged by the extension; the added formation is 2.400 m
clear of it. These three crossing features still require a single
coordinated crossing surface rather than separately overlaid meshes.
The signed-off s31 hard end and barrier remain untouched. No native
test, installation, metre credit or release is implied.

Replay from repository root:
```sh
/usr/bin/python3 tools/breakwater_qa/e05_pc18_extended_screen.py |
  cmp - docs/breakwater-docks/qa/e05-pc18-extended-screen.json
```
