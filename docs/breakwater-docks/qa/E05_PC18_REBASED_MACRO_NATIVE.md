# E05 PC18: rebased macro collar, exact test rejected

This controlled test compares two original packed terrain triangles in
world coordinates to an isolated pair of retained-plane witness fans
and a new 72-face collar under a single rebased collider. The anchor is
world (-60, 0.5199999809265137, 85) metres. Every local vertex packs exactly
to binary32. The hinge on the old common edge cannot be represented
exactly in world binary32. The before and after fixtures intentionally
share only the tested exterior witness region.

In Godot 4.8.stable.official.6b1d9928d at a fixed 60 Hz, 36/36 old and
new exterior locations retain support. All 72 collar face-centroid rays
and 30 seam rays hit; excluding the sole owner yields zero duplicate
collar hits. But **0/36** exterior signatures match exactly after subdivision: maximum
world height difference is 0.000179 mm and maximum normal-vector delta
is 5.96e-8. The largest collar and seam height residuals are 0.000179
and 0.000238 mm respectively. In the control arm, the same rebased
body and the two unchanged parent triangles reproduce **36/36**
signatures exactly, with zero position or normal delta. The drift is
therefore introduced when the parent triangles are recut into witness
fans, not by applying the common transform alone. Those near-float32-size differences do not
satisfy the exact native gate; do not swap full inherited terrain or
change the existing test tolerance. This does not establish missing
ground, player-observable motion, caps, or route continuity.

```sh
/usr/bin/python3 -B tools/breakwater_qa/e05_pc18_rebased_macro_fixture.py >/tmp/pc18-data.json
E05_REBASE_JSON=/tmp/pc18-data.json godot --headless --path . \
  --disable-render-loop --fixed-fps 60 -s tests/e05_pc18_rebased_macro_native.gd
```

Expected nonzero exit 1 and the JSON in e05-pc18-rebased-macro-native.json.
No collision, playable build, or completion ledger changed.
