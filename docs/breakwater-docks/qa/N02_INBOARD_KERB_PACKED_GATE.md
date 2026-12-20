# N02 compact inboard-edge candidate

Immutable baseline 6ea6fb8, Godot pinned 4.8 stable 6b1d9928d.
The 4m road keeps full 7.30m asphalt, negative-side footway and the
positive-side 0.16m kerb. It adds only a vertical wall at that exact
positive edge: no shoulder, feather, footing or walk projects
outward. No project/default or cap is edited or loaded by the emitter.

Replay in a warmed Godot project from checkout root:

```sh
godot --headless --path . --script tools/breakwater_qa/n02_inboard_emit.gd > /tmp/n02-emit.log
sed -n 's/^N02_INBOARD_EMIT //p' /tmp/n02-emit.log > /tmp/n02-emitted.json
/usr/bin/python3 -B tools/breakwater_qa/n02_inboard_footprint.py /tmp/n02-emitted.json
/usr/bin/python3 -B tools/breakwater_qa/n02_inboard_original_support.py /tmp/n02-emitted.json docs/breakwater-docks/qa/n02-inboard-original-native.json
```

The compact emitter produced 144 asphalt faces and 38 wall faces;
all 21 wall pins are literally on the positive cut XZ edge. The 240
literal per-band quads have zero projected holes and no outward
projection relative to the actual native face arrays; the coarse
legacy 20 cuts do not. The smaller of the 856 surveyed reserve
clearances is K3-20, 0.417633m, above the unchanged 0.40m gate.
The four captured original native road caps remain outside the
candidate, at least 4.069055m away.

Do not install these cuts as a native replacement yet. The compact
back wall was evaluated on the published grid in the exact geometry
constructor; when separately checked against the 84 ordinals of
original full-host macro triangles, only 8/21 bottom points have
literally equal float32 heights (largest discrepancy 0.000050292mm).
More importantly, two original source-face transitions meet the
literal back rim at provably nonrepresentable intersections, by
rational replay. Rounding only Y or retaining the broad 20 cuts is
not a fix. An exact shared anchor design still needs a separate opt-in native
protected-support gate, with unchanged asphalt and closures. The special back piece is not implicitly emitted by the
base scene, and neither a default nor an opt-in full map was mounted
by this compact gate. No rider, release or road metres.
