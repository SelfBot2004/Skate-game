# W402 east mouth: pinned native fixture, not released

The compact Godot fixture passes 4,885 checks. All 104 original
pavement probe dictionaries are unchanged. All 1,512 pinned
candidate face centroids have the expected single compact owner;
maximum support residual 0.002146 mm and maximum ±2 mm paired deck
seam height change 0.045538 mm. Measured maximum grade is 5.100274%,
below 5.3%. The candidate now includes the neighboring macro
hydrograde pin at XYZ −371.218147817, 0.974461777, 141.218147817;
the pin splits the adjoining ring without altering the published
unpinned plan report. Compact does not mount or claim surrounding
macro, original closures, approach arm, side fencing or traversal.

The separate full-host opt-in source in the unapplied patch retains
the complete original hard pavement collision shape and original
barriers. It checks the 104 removed shoulder/kerb source indices
against the committed ordered source coordinates before clipping
the newly occupied macro outside the old u−1.50 cut. It tests the
native new pavement, both deck and actual macro seams, and replays
all 1,233 unaffected original witness poses against the existing
1,333-entry locked baseline. Exactly 100 probes of deliberately
rebuilt shoulder/kerb are omitted from the unaffected test, not
waived for new physical support. Only the two replaced region
colliders may reindex faces: all positions, owners and normal
components must still match outside the replacement rectangle.

The old physical s10.22 and s20.53 stops never change. The planned
east cage, arm, both abrupt longitudinal end lips and subsequent
controlled traversal must be approved and mounted together before
any route release. No new length, opening, or default map result is
claimed by this diagnostic.

```sh
git apply docs/breakwater-docks/qa/w402-east-mouth-native-reproducer.patch
/usr/bin/python3 -B tools/breakwater_qa/w402_east_mouth_emit.py /tmp/w402-east-mouth.json
W402_MOUTH_NATIVE_JSON=/tmp/w402-east-mouth.json godot --headless --path . \
  --disable-render-loop --fixed-fps 60 -s tests/w402_east_mouth_compact.gd
W402_MOUTH_NATIVE_JSON=/tmp/w402-east-mouth.json W402_EAST_WITNESSES=/tmp/w402-east-old.json \
  godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/w402_east_mouth_full.gd
/usr/bin/python3 -B tools/breakwater_qa/w402_east_mouth_compare.py /tmp/w402-east-old.json HEAD
```

## Held full-world diagnostic (V1)

The real W402 host completed 4,817 native assertions with zero failures.
Source-to-installed owner build removed exactly the 104 identified old
kerb/shoulder triangles and preserved the entire 248-triangle hard deck.
1,512 emitted physical mouth faces, 14 newly cut outside-macro spans,
and real side-by-side contacts: deck seam Δ0.045538 mm; macro seam
Δ0.008225 mm; max support residual 0.002146 mm and native peak grade
5.100274%. The locked baseline compared 1,233 untouched witnesses
with zero protected failures, including 609 exact hard-pavement rays
and all 28 original closure rays. The edited kerb/tie collider face
ordinal changed on 224 otherwise identical samples.

**Do not accept or open V1:** independently projecting the actual
float32 mouth buffer reveals 3.259629e-9 m² overlap with protected
pavement and 5.932525e-7 m² of the replaced kerb/shoulder projection
not covered. The guard footprint clears 1,128 other protections by
at least 3.493080 m, but does not waive the exact old ownership
constraint. Real ray passage is not permission to ignore tiny
geometric residuals. Limit the extra macro pin to the outside
triangle only and retain the exact source offset segments at both
longitudinal ends in a separate V2 experiment. Keep both original
physical stops and the temporary cage closed.
