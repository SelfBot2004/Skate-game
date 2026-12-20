# J08 literal shoulder corner and per-source native closure

Pinned base 2d73c10930b0c0d0475315f3306b75423585eba9; uses the earlier
J08 shoulder-only corridor and exact crease pin evidence. Opt-in
offline/compact QA, pinned Godot 4.8.6b1d9928d at 60 Hz. No full
district mount or APK, no new road credit or lock removal.

Replace the single feather pin with a literal native source vertex
(-86.5824966430664,323.2025146484375). This removes the tiny shared
projected excess without consuming a hard carriageway point, any
of five restored original faces, or any of eight proved coupons.
Correctly order the three earlier inward terminal XYZ anchors.
The per-source triangulation then has three projected gaps, each
closed by using its already present native float32 cusp as a shared
boundary pin. Recheck all quantities; no geometric tolerances
used to promote any overlapping or uncovered area.

The added shoulder area relative to the held right anchor is exactly
2.4226028472e-6 m². No original guard overlaps, all 98 stored original
ray positions stay outside the addition, no original projected cap
intersection (nearest changed footprint .820412901 m), actual
N12 hard footprint remains 4.206099438 m away. Hard loss, restored-old
recut and coupon clipping all zero. Affected per-source partition:
zero holes, excess, pair overlap, cutter overlap and triangles
crossing an old plane boundary. The shared single triangulation
without old-plane preservation still crosses two old boundaries
and was not used for native proof.

Lift each affected triangle on its recorded original plane, reuse all
eight literal coupons as ordered world vertices, and retain exact
unchanged old source triangles. Compact native replay compares the
46 old triangles and 88 candidate triangles against all 42 original
MacroFormationCollision probe positions within the extracted local
window. The old control reproduces 42/42 exact positions/normals;
the new candidate also reproduces 42/42, no lost floor. This includes
all 13 previously failing signatures. It does not establish the
remaining 56 original whole-host probes, hard road support, actual cap
state (as opposed to XZ footprints), or route continuity. Do not
publish as an open route. The next gate is an opt-in exact splice
under the original single macro owner, preserving all other faces
verbatim, followed by full held native and stock-rider tests.

Reproduction (from repo root; requires prior staged/published
j08-native-cluster-corridor.json and j08-native-crease-pins.json):

```sh
q=docs/breakwater-docks/qa
/usr/bin/python3 -B tools/breakwater_qa/j08_literal_corner.py "$q" \
 > /tmp/j08-native-literal-corner.json
echo '812c1ab25bdb5e3b2f57b8bcca66cd7566754bdf7638eebc45d4ad3648e90189  /tmp/j08-native-literal-corner.json' | sha256sum -c -
/usr/bin/python3 -B tools/breakwater_qa/j08_plane_compact.py "$q" /tmp/j08-native-literal-corner.json \
 > /tmp/j08-native-plane-compact-input.json
echo '53e2b58df9696fb99830b57d8c97cfd390b2bde429aa17a015142d22ae652773  /tmp/j08-native-plane-compact-input.json' | sha256sum -c -
J08_COMPACT_PLANES=/tmp/j08-native-plane-compact-input.json \
 godot --headless --path . --disable-render-loop --fixed-fps 60 \
 -s tests/j08_plane_compact.gd
```
Expected compact exit zero with J08_PLANE_COMPACT marker and no
candidate or baseline mismatches.
