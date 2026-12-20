# W402 actual-emitted atlas constraint at the revised two-pin mouth

The original mounted MacroFormationCollision snapshot has six native
source faces touching this review window. The first two (18226, 18227)
are untouched. The proposed regrade intersects only actual emitted
19070, 19071, 19072 and 19073. This is narrower than the old pre-fan
input set of eleven clipped polygons, some of which were not physical.
Changed-only pre-fan grouping leaves all 84 unaffected input polygons
literal but still has twelve nonrepresentable boundary crossings.
It does not solve the exact ownership condition.

The physical replay uses the precise V3-bound two-pin report for
the new exterior (same protected hard deck and original 104 repair
coverage). Retained original physical faces still fail the exact
float32 cut projection. The small-face counts refer only to a
horizontal projected area proxy under 5e-5 square metres, not changing
or invoking the actual production three-dimensional fan threshold.

For the next native fixture, treat physical 19071/19072 as an
explicit side-return ownership review rather than simply allowing
their skinny remnants to disappear. Combining those two original
physical macro faces with the candidate adds about 0.001005 m² beyond
its current mouth and touches the prior W402 envelope by about
0.00000824 m² (zero protected hard overlap). That literal sleeve is
not approved; resolve the toe/owner boundary structurally and keep
the original hard pavement and both caps exact. Keep the real atlas
diagonal pins, not its rounded shadow edges. No full or compact world
was mounted for this offline screen, no permission to open or count.

For replay apply the opt-in W402 V2 and then incremental V3 reproducer
patches to an isolated checkout (their offline GEOS helper is needed).
Regenerate the original macro capture JSON and V3 payload per the
previous handoff, then give the independent two-pin report to the CLI:

```sh
/usr/bin/python3 -B tools/breakwater_qa/w402_east_physical_conforming_screen.py \
  /tmp/w402-original.json /tmp/w402-east-v3.json \
  --two-pins docs/breakwater-docks/qa/w402-exact-v3-two-pin.json
```

The comparison requires empty symmetric difference and empty
bidirectional boundary differences. The expected process exit is 1
because the exact physical projection still fails. No tolerances or
contact policy were changed.

## Bounded source face 19073 compact result

Face 19073 alone now passes exact binary32 planned area and both
boundary differences. It owns all 156 authoritative actual collar
rays in the captured original world near the failed V3 pose. Against
that one bounded source face, the once-cut compact Godot fixture
passed 680 checks (54 physical retained triangles, unchanged real
3D fan cutoff, 156 sole-owner supports). The compact original
replayed all 156 captured actual original points and normals exactly.
The key lost pose returns at precisely its original XYZ after the
bounded re-cut. Maximum re-cut height error across all 156 samples
was 0.000357628 mm; maximum normal vector change 8.1502992e-7.
The re-cut normal arrays are not identical to the previously emitted
monolithic face. Do not claim exact preservation of native shape or
normal data, or that this bounded pass clears the remaining cells.

Faces 19070, 19071, 19072 still fail independently with respective
binary32 missing areas about 8.833509e-6, 3.653833e-6, 4.180979e-7 m²
and respective extras 5.774228e-6, 3.703073e-6, 1.939861e-6 m².
No full host or trial rider was started; nothing opened.

Add the CLI option below to the source conforming screen above to
generate the isolated compact payload (the aggregate screen still
correctly exits 1), then apply only its test replay patch:

```sh
# Add to w402_east_physical_conforming_screen.py invocation:
# --emit-face-19073 /tmp/w402-face19073.json
git apply docs/breakwater-docks/qa/w402-face19073-bounded-compact-reproducer.patch
W402_FACE_19073=/tmp/w402-face19073.json godot --headless --path . \
  --disable-render-loop --fixed-fps 60 -s tests/w402_face19073_bounded_compact.gd
```
