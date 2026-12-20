# J08 exact shared-height right feather, compact native

Pinned source 2d73c10930b0c0d0475315f3306b75423585eba9 and actual
local captured road/macro input reports; Godot 4.8.6b1d9928d, fixed
60 Hz. No second full mount. This is a distinct compact test after
the full macro-only gate, not a passed whole road.

Choose each actual macro boundary Y as the shared shoulder height.
At the one ambiguous macro apex use the literal old-source vertex
height. Change only three original RightFeather vertex locations
(seven triangles) by at most 0.000059605 mm in Y; the apex updates
two macro faces by one ULP. Other road regions, including hard
asphalt, are byte-for-byte geometrically unchanged. The new two
shoulder wedge footprints remain the exact packed projected ones.

Standalone wedges: 47/48 correct native road owners, worst height
residual 7.581085 mm; reject. Merge the thin wedge with its actual
adjacent RightFeather triangle (original index 7) and flip the
internal diagonal. The same exact projected partition now gives
47/48 correct, max 0.001221896 mm. The remaining ray is a native
false macro competitor even though packed OGR ownership is disjoint.
Isolate all macro faces individually: only face index 49 generates
this false ray: original source ordinal 33071, replacement subface 0,
full-spliced ordinal 33087. Both cyclic winding-preserving vertex orders of
that exact same immutable XYZ triangle remove it. In the archived
ordered splice the triangle is original macro ordinal 33071,
replacement subface 0, and full-splice ordinal 33087.

Merged diagonal plus either cyclic order: 48/48 correct road-owner
rays, all 42 original compact macro height/normal witnesses still
exact, maximum wedge ray residual 0.001221896 mm. No ray-snap,
tolerance change, area overlap or hard terrain change. Use rotation
1 as the reproducible candidate. Left and terminal returned feather
(.703470575 m² in aggregate) is still not rebuilt in this fixture.
Before signoff, integrate only the intended held road-side mesh,
represent the rest of the shared outer boundary consistently and
repeat full exterior/cap and stock gates.

Reproduce with the measured `j08-native-road-mesh-world.json` and
`j08-native-road-shoulder-screen.json` (their compact generation is
described in J08_FULL_HELD_MACRO_SPLICE.md):
```sh
q=docs/breakwater-docks/qa
/usr/bin/python3 -B tools/breakwater_qa/j08_canonical_shoulder.py "$q" --merged \
 --compact /tmp/j08-native-plane-compact-input.json --road-mesh /tmp/j08-road-mesh.json \
 > /tmp/j08-canonical-shoulder-merged.json
J08_SHOULDER_PLAN=/tmp/j08-canonical-shoulder-merged.json J08_MACRO_FACE_ROTATION=1 \
 godot --headless --path . --disable-render-loop --fixed-fps 60 \
 -s tests/j08_canonical_shoulder_gate.gd
```
Exit zero expected for this compact candidate only.
