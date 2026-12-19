# Closed N02 early freight join

This opt-in companion joins already-built N02 ReserveN02Lower
(s9.75–16.75) and NorthN02S01975 (s19.75–72.25). Exactly **3.00 m**
of native hard road at s16.75–19.75 is new, making **62.50 m** in
one closed preview. The same survey profile, 7.30 m carriageway and
asphalt crown continue through the join. Existing full walks are on
opposite sides of the two old approaches; shoulder widths transition
inside the authorized formation. It does **not** create a pedestrian
crossing or assert a continuous full-width footway.

Both outside panels retain their original shape and route references.
Only the two temporary inward feathers and their close-off panels are
replaced. Junctions, permanent crossing reservations, props and the
ordinary SkateLab project are not changed. This is not an Android,
stock-rider, public access or drainage approval.

```sh
N02_EARLY_EXACT=/tmp/n02-early-exact.json \
  godot --headless --disable-render-loop --fixed-fps 60 --script tests/n02_early_join_gate.gd
/usr/bin/python3 tools/breakwater_qa/n02_early_join_footprint.py /tmp/n02-early-exact.json
```

Do not add the independently published N02 s280–288 lamp splice as
new work under this entry. It has its own verified scene and two-era
ledger records may not list it consistently.
