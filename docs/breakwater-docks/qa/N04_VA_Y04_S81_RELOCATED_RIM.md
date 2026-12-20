# N04 s81 whole-source-face rim relocation

This offline screen moves the lock line beyond whole steep source faces, not
by another sub-centimetre adjustment to the previously rejected pins. The
shape input comes from enabled Godot collision shapes in the unchanged held
district. Local extraction includes uncut triangle vertices even when the
projected triangle crosses the extraction window.

```sh
N04_VA_MOUNTED_EXPORT=/tmp/n04-s81-source-faces.json \
  godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/n04_va_y04_s81_source_faces.gd
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_relocated_rim.py \
  /tmp/n04-s81-source-faces.json
/usr/bin/python3 tools/breakwater_qa/test_n04_va_y04_s81_relocated_rim.py
```

Any source triangle crossing the candidate perimeter at over 5.3% is enclosed
whole, with the clearance buffer put outside its original projection. Repeat
if that move runs across another steep face. Exiting the surveyed extraction
window, touching protected hard geometry, or failing projected source coverage
all reject the candidate. Passing this screen would be permission to take
fresh native perimeter probes only; it does not establish legal grading,
support, retained controls, a connected route or construction credit.

## Native result: all three relocations rejected

Pinned Godot `4.8.stable.official.6b1d9928d` exited zero on baseline
`6a5ddbfa9f20ad7622708afef38ff525ddc018f5`: 247 held-host checks and
220 edge samples, with all 10 locked gate and 12 external stop hits. The
[original native face dump](n04-va-y04-s81-source-faces-native.json)
replays the [OGR result](n04-va-y04-s81-relocated-rim.json) exactly.
The run log SHA-256 is
`203b5ffa63ce4b8752f1e06fb45fa3c7e80d63b69e0a739435a2fa51635830b7`.

All three 5/15/25 mm trials absorb the same seven contiguous steep
`N04Arm3RightFeather` source triangles before reaching the edge of
the extraction window. At that point they already intersect the original
`N04Arm3RightFootway` by 0.005609 / 0.017063 / 0.028833 m² respectively.
Expansion beyond the window cannot undo that overlap. This blocks the
uniform whole-face expansion strategy, not every possible grading layout.
A future nonuniform fix should test a single-owner grade at the original
protected footway edge without cutting its footprint; do not simply widen the
buffer or re-fan either rejected old ring. No geometry or holds were altered.
