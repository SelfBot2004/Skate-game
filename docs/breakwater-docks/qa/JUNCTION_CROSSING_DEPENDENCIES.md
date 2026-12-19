# Held junction and pedestrian crossing dependency screen

This is a planning inventory, not a new road or proof of usable pavement.
It covers all **25 junctions and 52 physical crossing candidates** (58
underlying route records). Every one remains held.

The reproducible screen distinguishes three cases:

- **Same-road reserve overlap:** 30 positive-area pairs forming 19
  multi-site groups. Design the common pavement once. For example,
  J06/J15 share 92.2823 m² of reserve on N02, with PC15 coupled into that
  group via J15. On N05, J12/PC48 share 115.170 m². Crossing clusters
  PC06/PC32 (E01) and PC05/PC33 (E03) each need a joint review without
  losing either linked pedestrian route.
- **Nearby reserves on distinct roads:** nine pairs must be coordinated
  spatially but do not imply a common carriageway. PC12/PC13 overlap
  69.7795 m² this way. Do not combine the obligations or assume the roads
  meet at grade.
- **No overlap with other held-site envelopes:** 29 sites are isolated in
  this specific screen. They may still intersect ramps, walks, utilities,
  or other plan objects. Isolation alone is not a clearance pass.

## Start with J19
J19 (E03/E05) and J20 (E03/E06) are useful candidates for native point/grade
inspection. The 8 m central reserve for each contains no positive-area
overlap with other represented non-advisory plan footprints, excluding
its own named roads. J19 is first: its E03 north/south portal edges are
1.843 m and 1.907 m along survey from staged pavement, and E05 is 4.25 m
away from its hold. Projected nominal centre levels are 0.6634 and
0.6630 m. At J20, the closest staged E03 end is 2.547 m from its hold
and E06 is 9.75 m away. J10 has short approaches, but the central reserve
overlaps K3-21 (skate route) by 14.1586 m²; coordinate access first. These
are **chainage and central-reserve measures**, not a declaration that
freshly expanded approach footprints or swept paths fit.

Next gate: survey the actual capped approaches and inherit their exact
lane/crossfall data. Reassess crossings, kerb returns, approach feathering
and protected access outside the 8 m disk. Require one shared pavement
ownership partition rather than overlapping road cuts, preserve outer
physical caps and all unresolved crossings, then run native collision and
strict stock-rider tests in an opt-in scene. Do not remove a crossing,
transfer traffic, or change default gameplay on this evidence.

## Reproduce

```sh
/usr/bin/python3 tools/breakwater_qa/junction_crossing_dependencies.py --verify
/usr/bin/python3 tools/breakwater_qa/test_junction_crossing_dependencies.py
```

The [full report](junction-crossing-dependencies.json) uses the public
road ledger, the R7.2 crossing ribbons and junctions, and R7.4 terrain
profile overrides. Junction buffers are 8 m, crossing ribbons 6 m.
Initial survey projection uses 100 mm stations; the regression confirms
the same dependencies and registered hold decisions at 50 mm.
