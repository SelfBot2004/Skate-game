# R401 W402 isolated continuous test

The played game, heavy road scene and reserve companion are unchanged. In this
standalone fixture the existing R401 s255.75–268.25 left-footway approach and
s271.25–318.75 north approach use one surveyed 7.3 m carriageway with separate
collision regions. The only net gap is s268.25–271.25, **3.0 m**. The complete
63.0 m closed fixture is not new mileage. A narrow right-side maintenance
edge on the south approach widens continuously between the two former caps.
It meets the original north footway at s271.25, not a continuous walk route.
Crossfall, shoulder support and nominal formation are checked separately;
retained physical limits are tested at s255.91 and s318.59.

No access to W402 or through J23/J25 is opened. All older fixture sources and
their original caps remain available. This test is not a substitute for strict
stock riding or release approval.

```sh
R401_W402_JOIN_NATIVE=/tmp/r401-native.json godot --headless --path . \
  --disable-render-loop --fixed-fps 60 -s tests/r401_w402_join_trial_gate.gd
EAST_BASELINE_NATIVE=/tmp/pass4.json godot --headless --path . \
  --disable-render-loop --fixed-fps 60 -s tests/east_baseline_footprints_dump.gd
/usr/bin/python3 tools/breakwater_qa/r401_w402_join_footprint.py \
  /tmp/r401-native.json /tmp/pass4.json
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74R401W402JoinTrialQA.tscn \
  r401_central_center_at r401_central_right_at R401W402JoinCarriageway/Collision \
  r401_central_terminal_guard 255.75 318.75 3.65 --spot --full-span-time --unbraked-hold
```

The full [road completion inventory](../../../docs/breakwater-docks/qa/road-completion-inventory.json)
lists every missing interval, including junction reservations. The
[independent J22/J25 dependency report](../../../docs/breakwater-docks/qa/industrial-finish-dependencies.json)
keeps their paired walking/skate crossings and freight clearance requirements separate from this short join.
