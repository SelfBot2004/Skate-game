# J08 full held original-host macro splice

Source baseline 2d73c10930b0c0d0475315f3306b75423585eba9 with the
local literal-corner, shoulder corridor and crease proof inputs.
Pinned Godot 4.8.6b1d9928d, fixed 60 Hz, one full original
N03CompactApproachesQA host. No scene file was changed.

The fixture verifies all 46 extracted original triplets by full
native ordinal and replaces 13 only inside the original single
MacroFormationCollision shape. 34,574 of 34,587 original macro
faces were copied literally in their original relative order; the
revised shape contains 34,629 faces. Both the original and switched
shapes reproduce all 98 original protected world floor rays exactly.
The 90 original native cap records and 42 original two-way cap ray
signatures stay exact. Exit zero and no errors. The existing road is
not swapped. This gate is full-host **macro-only** evidence, not an
open or playable road join.

The separate compact road-side emitter independently exports actual
world Y and XZ for 392 native candidate overlay triangles, with
projected arrays equal to the previous native footprint. The proposed
boundary returns .703470575 m² from the old projected cutter: an
approximately .031516882 m² left feather adjustment and .671944974
m² terminal fade adjustment, with no lost original candidate
carriageway, kerb or apron. The .657190734 m² new area can be projected
as two float32 triangles without gap/excess. Their three existing
rim vertices belong only to the mutable RightFeather and differ
between existing native road and revised macro Y by 1–4 f32 ULP.
The new literal old-source apex currently has two possible macro
heights one ULP apart. These require one shared XYZ interface and
retest; do not overlay unchanged feather. No full assembled road,
stock-rider run, device build, cap opening or metre credit.

Macro reproduction from repo root:

```sh
q=docs/breakwater-docks/qa
/usr/bin/python3 -B tools/breakwater_qa/j08_literal_corner.py "$q" >/tmp/j08-corner.json
/usr/bin/python3 -B tools/breakwater_qa/j08_plane_compact.py "$q" /tmp/j08-corner.json --splice \
 > /tmp/j08-splice.json
J08_FULL_MACRO_CANDIDATE=/tmp/j08-splice.json \
 godot --headless --path . --disable-render-loop --fixed-fps 60 \
 -s tests/j08_full_macro_splice_gate.gd
```

For the independent native road Y export, in an isolated scratch
checkout apply the historical j08-source-face-witness-reproducer.patch
to supply the trial constructor then run `tests/j08_native_road_mesh.gd`
with the same Godot flags. Extract JSON from J08_FULL_ROAD_METRIC.
Use the compact input generated without `--splice` as the last
argument to the screen. With the road JSON marker stripped to
`/tmp/j08-road-mesh.json`:
```sh
/usr/bin/python3 -B tools/breakwater_qa/j08_road_shoulder_screen.py "$q" \
 /tmp/j08-corner.json /tmp/j08-road-mesh.json /tmp/j08-native-plane-compact-input.json
```
