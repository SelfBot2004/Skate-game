# W402 V4 source-based recovery: native collar passes, exact geometry withheld

The original unchanged full host measured all 156 real atlas collar
poses around the V3 missing arm point. The named missing point was
supported by the original MacroFormationCollision face 19073/slot 0
at XYZ [−370.939147949219, 0.974364638329, 142.127304077148].
The lossless source snapshot contains 8 pre-east clipping callbacks,
6 actual nearby native macro faces, all 156 rays and both retained
old gate polygons. Original cut output is passed through unchanged
in the read-only capture fixture.

V4 subtracts one unified V3 cutter per actual original source polygon,
never recursively re-clipping an edited face by another cutter.
It copies 84 unaffected original polygons verbatim, changes only two
actual source callbacks, clips 11 original polygons once and lifts
125 resulting fragments on their identified original planes. The
native compact shape deliberately matches the original source winding.
All 3,272 checks pass including all 156 original collars with solely
macro support. The named pose is supported again at the exact XZ
and height 0.974364578724 m (0.000059605 mm below original). Max
original collar height difference is 0.000298024 mm; mouth face
centroids still have no competing floor.

**Still withheld**: exact binary32 geometry exposes 1.22513431e−5 m²
missing and 3.39809250e−6 m² extra after re-rounding the retained
macro partition. One mathematically positive fragment collapses in
binary32 (pre-round area 1.159449e−11 m²), and 22 emitted fragments
(total area 0.000123200007 m²) would be discarded by the unchanged
native fan cutoff. Do not open the held cage or run the stock rider on
this shape. No V4 full/cage mount was performed. Next use shared,
representable snapped boundary vertices jointly on old-plane macro
and the new mouth and construct nondegenerate fan cells through those
same vertices; do not merely round the retained macro in isolation,
relax residual gates or weaken the native fan cutoff.

Reproduction from the handoff:

1. Apply the existing V2 and incremental V3 candidate tooling and
   `w402-east-original-macro-collar-reproducer.patch`, in an isolated
   worktree only. It adds a read-only original macro harness and the
   compact macro-only probe, not a live map change.
2. Unpack the exact original JSON snapshot via base85 + zlib and verify
   its SHA-256 before use, or reproduce with the read-only capture and
   the exact held guard-plan input.
3. Generate the same V3 mouth payload, then:
```sh
/usr/bin/python3 -B tools/breakwater_qa/w402_east_macro_once_per_face.py \
  /tmp/w402-original-macro.json /tmp/w402-east-v3.json --emit /tmp/w402-v4-cut.json
W402_V4_PRECISE_CUT=/tmp/w402-v4-cut.json \
W402_PRE_EAST_CAPTURE=/tmp/w402-original-macro.json \
W402_MOUTH_NATIVE_JSON=/tmp/w402-east-v3.json \
  godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/w402_east_macro_once_compact.gd
```
The offline check exits 1 as designed because exact geometry still
rejects. The compact then passes as a diagnostic only.
