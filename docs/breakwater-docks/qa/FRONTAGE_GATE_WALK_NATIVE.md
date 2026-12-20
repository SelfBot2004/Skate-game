# Closed W6-GATE public-arrival footway interior

The opt-in fixture adds one 5.50 m interior span at s3.25–8.75
(X −327; Z −96.75 to −91.25 m) in the existing public-arrival survey.
It has 2 m clear concrete, two .16 m physical side kerbs, and two closed
end panels. The gatehouse threshold, staff walks, junction, and circulation
routes stay held. The playable game is unchanged.

The [plan screen](frontage-gate-walk-screen.json) clears 2,320 protected
features with 0.414 m minimum distance to the FT01 access link, 2.674 m to
ACC-B01, and 7.417 m to J01. It uses the complete kerb and cap envelope.

The mounted gate compares the original closed B01 door ray and 40 old
gatehouse cap-hit rays before and after adding the candidate. Thirteen
previous frontage decks supply 936 support probes, and original road
floor rays and all 80 road cap footprints remain in the regression gate.

```sh
/usr/bin/python3 tools/breakwater_qa/frontage_gate_walk_screen.py
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  --script tests/frontage_gate_walk.gd
```

The [native report](frontage-gate-walk-native.json) records 1,814 checks
and zero failures on Godot 4.8.stable.official.6b1d9928d: all 41 exact
B01 gate contacts, 982 retained approach/side/deck hits, 120 old road
probes and 80 road holds, plus 352 new deck/kerb hits and 56 physical
two-way cap hits.
