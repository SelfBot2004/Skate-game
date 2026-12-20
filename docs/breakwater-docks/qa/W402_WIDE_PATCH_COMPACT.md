# W402 wider terrain-owned patch: compact native check

The prior partition cannot round the long shadow edge into separate
owners. The proposed wider soft-terrain owner uses 21 literal perimeter
pins and 115 retained terrain faces. All projected coverage, both
boundary differences and floor-owner overlap are exactly zero against
the proposed cut. No original pavement, preserved shoulder, caps or
untouched macro faces overlap the patch. Old macro removed is wholly
under its replaced toe. GDAL checked 1,128 guards; nearest 4.131 m.

Leaving the accepted mouth height intact produces two approximately
102.21 mm longitudinal-side returns, explicitly vertical kerb risers,
not rolling or walking surfaces. A buried 10 mm footing lets the 192
packed riser triangles pass the existing native shape cutoff without
moving the exposed floor. Final retained terrain grade peaks at 0.10245%;
the graded mouth remains unchanged under 5.3%.

Compact Godot on actual captured terrain source: all 156 original floor
height witnesses, 171 prospective floor checks including 30 deliberately
separated observers, 13 exact stem edges and both guarded lip pairs.
All 24 two-sided wall rays and 24 capsule sweeps blocked at their intended
returns; all six axial rider-size sweeps stayed clear. 52 old native
XYZ+normal pairs reproduced exactly; worst retained sampled old height
difference 0.000238419 mm. Compact fixture is not an integrated terrain
mount or a controller ride. No full-map access, road credit or cap change.

## Replay

Use a disposable checkout. Apply the existing V2 and V3 exterior
reproduction patches from this directory, in order, solely to supply
their existing GEOS helper. The then-generated payloads below belong
in scratch, not tracked assets.

```sh
q=docs/breakwater-docks/qa
p=tools/breakwater_qa
n="$q/w402-relocated-native-baseline-capture.json"
d="$q/w402-relocated-deck-source.json"
/usr/bin/python3 -B "$p/w402_relocated_exact_end_rings.py" "$d" --payload /tmp/w402-mouth.json
/usr/bin/python3 -B "$p/w402_wide_patch_owner.py" "$n" "$d" /tmp/w402-mouth.json >/tmp/w402-owner.json
/usr/bin/python3 -B "$p/w402_wide_patch_vertical_returns.py" "$n" /tmp/w402-owner.json /tmp/w402-mouth.json --foundation-depth-m .01 >/tmp/w402-risers.json
/usr/bin/python3 -B "$p/w402_wide_patch_fixture.py" "$n" /tmp/w402-risers.json /tmp/w402-mouth.json >/tmp/w402-fixture.json
W402_WIDE_FIXTURE=/tmp/w402-fixture.json godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/w402_wide_patch_compact.gd
```

Before any full held overlay, prove exactly the seven authorized source
face replacements against actual runtime identities (19074, 19075 and
19678–19682), literal perimeter and all old caps/hard signatures. Test the
original guards and legacy floors in the inherited world both outside
and inside the held corridor. The actual controller must still ride both
directions without contacting the returns or losing floor.
