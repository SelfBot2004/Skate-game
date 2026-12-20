# Capped access footways: B13, B15 and west W6-P04

This opt-in scene retains both prior frontage batches as its host; each
new leaf has 2 m clear concrete, kerbs, and both physical end closures.
The surveyed hard intervals are ACC-B13 s1.75–5.75 (4 m), ACC-B15
s11.75–15.75 (4 m) and W6-P04 s2.25–7.00 (4.75 m). W6-P04's previously
credited s25–33.5 leaf is separate and unchanged.

[GDAL plan screen](frontage-walk-third-screen.json) checks 2,320 protected
features per new leaf as well as clearances between all three exact
construction envelopes. The mounted Godot gate checks pavement, kerbs,
all six physical new cap boxes, 504 samples of the seven previous decks,
and original road probes and cap footprints. It tests each footprint as
a closed preview, not a through route. Road length and the playable game
are unchanged.

```sh
/usr/bin/python3 tools/breakwater_qa/frontage_walk_third_screen.py
godot --headless --disable-render-loop --fixed-fps 60 \
  --script tests/frontage_walk_third_gate.gd
```

[Native report](frontage-walk-third-native.json): Godot
4.8.stable.official.6b1d9928d exited zero, with 1,932 assertions,
816 deck/kerb hits, 168 two-way cap hits, 612 exact retained side, approach
and older deck samples, 120 original road hits and 80 unchanged road cap
footprints. The three guarded spans add 12.75 m of unique closed footway.
