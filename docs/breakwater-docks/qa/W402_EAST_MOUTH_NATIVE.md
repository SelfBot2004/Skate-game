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

The full held host loaded and passed 4,817 checks. It removed exactly
104 original replaceable faces and retained the entire 248-face original
hard pavement, all 1,233 unaffected rays (609 original pavement and
28 original barrier rays) and actual macro support at its outer seam.
Its largest grade was 5.100274%, deck seam height change 0.045538 mm,
macro seam 0.008225 mm, and new floor residual 0.002146 mm. The
224 ordinal changes are only in the two deliberately repaired regions;
protected positions, normals and owners all still match.

The exact whole-mouth float32 GIS audit still **withholds** acceptance:
3.259629e−9 m² overlaps the protected pavement plan, and 5.932525e−7 m²
of the original replaceable footprint is not covered exactly. All
1,128 other guards were clear. Native probe success does not waive
either residual. Pin the new macro-edge breakpoint locally without
reinterpolating the old deck/kerb ring and audit before another release
trial. See [full result](w402-east-mouth-full-native.json).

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
