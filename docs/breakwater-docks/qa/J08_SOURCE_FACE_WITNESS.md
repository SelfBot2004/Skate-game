# J08 mounted source-face and shared-edge witnesses

This diagnostic instruments the previously rejected exact-prefix splice, not
a different road candidate. It retains all existing protected support and
cap comparisons. Neither the test patch nor any collision changes are
installed. Road credit remains zero.

The additional probes sample three points at each investigated station and
offset: exact station, and 2 mm to either side laterally. The probe records
the actual native hit, shape ordinal and nearby original/candidate triangle
triplets; matching bounding boxes are not assumed to mean actual support.
OGR independently identifies the supporting projected triangles and clips the
actual native source triangles against the union of the downstream cut quads.
The reducer copies untouched triplets exactly and lifts any replacement
triangles back to the original source plane. This is a *local* offline
diagnostic, not a replacement full-terrain patch or a native approval.

```sh
git apply docs/breakwater-docks/qa/j08-source-face-witness-reproducer.patch
timeout 600 godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/j08_one_owner_mounted.gd > /tmp/j08-witness-native.log 2>&1
sed -n 's/^J08_MOUNTED //p' /tmp/j08-witness-native.log > /tmp/j08-witness-native.json
/usr/bin/python3 docs/breakwater-docks/qa/j08_source_face_witness.py /tmp/j08-witness-native.json
```

## Result

Godot held both previews and reproduced 14 protected mismatches across
579 checks (expected exit 1): 90 original caps exact, 84 new/old panel
rays and 304 new-surface rays. Twenty-one auxiliary witness rays were
recorded in each preview. At s393/u0 the ray is exactly on a **six-face
shared vertex**; all six originals and their order are unchanged, same
height and owner, but the two native normals select different incident
facets. Both lateral 2 mm probes retained exact native height and normal,
each with only one XZ-containing face. The original exact centre-ray
assertion is intentionally still enforced. A deterministic centre-vertex
tie strategy is still needed before release.

At s397/+5.1 and s398/-5.1 the witness is about .910 m outside the new
cut, but its original supporting face intersects the downstream cutter by
4.151352 m² and 2.413499 m² respectively. Unaffected witnesses at
s394.5/-5.1, s395/+5.1 and s396/-5.1 retained byte-exact local supports.
At s399/+5.1 the surrounding local face set changed, but the exact
witness's original support remained present and the native hit matched.

The OGR local reducer preserves nine original faces verbatim, clipping
three once against the union. This demonstrates which source planes
must survive cutting, not whether the replacement triangles preserve
every exact native witness. Next extract the entire affected native
macro tile set and replay replacement support, retaining closure; still
no road credit or release.

For the centre-vertex case, test keeping the **entire** original
carriageway ConcavePolygonShape3D and its face order untouched, and
adding only a non-overlapping extension as a second shape of that same
physical collider. This keeps the old acceleration structure intact.
First measure the real old terminal edge; do not insert a second
overlapping owner or assume the pinned station is the complete existing
shape extent.
