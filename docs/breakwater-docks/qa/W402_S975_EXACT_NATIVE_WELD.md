# W402 original incident-plane preservation, s9.75

The candidate reproducer is unapplied and runs only against the held
Godot test scene. It preserves 1,160 original s9.75+ source triangles
in the existing five regions, both exact incoming original cut quads,
and matches the original start-of-retained-ring vectors bit-for-bit.
The new graded approach ends at s9.75 in separate regional collision
owners; the original two physical panels are untouched.

Full candidate and baseline each yielded 1,333 nonempty signals.
All seven prior station-10 native deviations disappeared, but exact
fit is still **rejected**: six old centerline ray normals differ
(s10.25, 11.25, 12.75, 18.75, 19, 20), 1,299 differ only in face index,
and all 28 original panel signatures are exact. Every differing floor
keeps the same physical point, owner and shape. Maximum normal
vector delta is 0.000171736 at s20; the other five are ≤9.51e-8.
Godot elapsed: candidate captured 265.941s, original 382.155s, exit 1.
No new stop was exercised because that follow-up was strictly gated
on the exact original collision comparison.

## Frozen original

The original 1,333 witness dictionaries are losslessly saved in
`w402-original-native-signatures.json` (zlib/base85; original JSON
SHA-256 954e586dfe6b2625ac3514d826ab9778f8f1070d45bc204da577cac9cf33eb77).
This hash is identical on both the older b80c3105 mount and current
9435357f original. The tool pins the original scene blob, exact Godot
binary and tracked runtime directory/data trees including the loaded
R7.1 registers. If any fingerpinned runtime data or engine changes,
remount rather than accept the cached original. Candidate must be
isolated additions only, with base original runtime paths untouched.

```sh
git apply docs/breakwater-docks/qa/w402-s975-native-weld-reproducer.patch
W402_WITNESS=/tmp/w402-s975 godot --headless --path . --disable-render-loop \
  --fixed-fps 60 -s tests/w402_join_paired_witness.gd
/usr/bin/python3 -B tools/breakwater_qa/w402_capture_signatures.py compare \
  /tmp/w402-s975_candidate.json HEAD --baseline \
  docs/breakwater-docks/qa/w402-original-native-signatures.json
```

Do not weaken normal/shape agreements or relabel this as an approved
path. A distinct fallback is to join at the complete original outer
ring at s9.00 with zero overlap. That would preserve the entire
original collision shape and face ordering, not merely its suffix.
