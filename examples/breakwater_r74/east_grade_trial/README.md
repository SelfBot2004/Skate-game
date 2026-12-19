# E01 trial between PC06 and the central approach

This optional, physically capped design adds **19.25 m** of previously
unbuilt surveyed E01 chainage, s68.50–87.75. The full 7.30 m asphalt
width remains. This specific section is a temporary sealed flush-edge
prototype, not a full kerbed road section, pedestrian facility, or
permission to open the road. No new crossing, drainage connection, or
traffic operation is represented.

The conventional ±4.48 m maintenance formation does not fit the
unaltered K3-04 and W6/ACC-B16 envelopes. PC06/PC32 block the previous
end, and the W6-B20/ACC-B20 squeeze blocks the next part. Instead of
moving those areas, the crown is rebuilt over the native ground at each
projected lane edge, with a 0.13 m flush material transition outside
each 3.65 m half-width. This transition does not replace or narrow any
registered path. The revised center shifts no more than 0.16 m in the
ribbon frame. The 1.25 m terminal transitions are outside the hard
mileage and remain behind both physical hold panels.

This design is not substituted into a default or earlier QA scene.
Run the explicit opt-in trial and the existing unchanged cap witness:

```sh
godot --headless --editor --import
E01_FLUSH_FOOTPRINT=/tmp/e01-flush-native.json \
  godot --headless -s tests/e01_flush_trial_gate.gd
godot --headless -s tests/breakwater_r74_road_batch_holds_gate.gd -- \
  res://examples/breakwater_r74/east_grade_trial/ClosedE01FlushTrialQA.tscn
```

Reproduce the prior Pass4, prior east follow-up and E02 WST15 native
exports using the instructions in the two east layout folders. Then:

```sh
/usr/bin/python3 tools/breakwater_qa/e01_flush_trial_footprints.py \
  /tmp/e01-flush-native.json /tmp/east-pass4.json \
  /tmp/east-followup.json /tmp/east-existing-e02.json
```

No stock-rider or Android approval is inferred from geometry or closure.
