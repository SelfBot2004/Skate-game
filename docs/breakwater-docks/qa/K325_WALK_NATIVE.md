# K3-25: 8 m of verified closed footway

Second straight leg of K3-25 near the southern dock approach,
s12.92261753–20.92261753. This is a separate, opt-in 3.5 m clear
footway with physical barriers at both ends, not a new connection.

GDAL screens 902 reserves. The 30.56 m² constructed footprint stays
1.465 m from planned W3-07, and a deliberately wider 42 m² screening
rectangle keeps 0.518 m clearance. Both remain within the surveyed land.
Native Godot at fixed 60 Hz passed **1,145 checks**, including
512 deck and kerb rays and 56 two-way physical barrier rays. It also
preserved 80 inherited road barrier footprints, 120 original roadway
rays, 66 side/approach rays, all 72 original K3-24 floor rays and all
20 original K3-24 barrier rays. Peak measured grade was 0.501%.

The initial test reported six comparison mismatches in old K3-24
floor rays when reconstructing their height from a packed Vector3.
Reusing the exact original query objects gives identical before/after
results. The new deck and end-barrier results matched exactly between
the runs; no geometry, threshold or guard authority changed.

The result credits 8.0 m only in the closed-footway ledger.
The default playable scene, road count, crossing access and Android
build are unchanged.

```sh
/usr/bin/python3 -B tools/breakwater_qa/k325_walk_screen.py
godot --headless --path . --disable-render-loop --fixed-fps 60 \
 -s tests/k325_walk_gate.gd
```
