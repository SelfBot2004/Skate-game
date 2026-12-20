# W402 exact native regression: candidate remains held

The earlier functional test passed 11,691 assertions. This stricter
two-host comparison then rejected the candidate: 1,333 witnesses per
host, with no missing witness or owner changes and all 28 original
panel hits exact. 1,294 witnesses change only the face ordinal (the
candidate prepends faces to each original region). Eleven floor
witnesses change more than face ordinal:

- Seven exact station 10 points select a different native normal at
  the splice even though the 1,120 downstream triangle inputs and
  their station-coordinate arrays were byte-identical. Maximum normal
  vector delta 0.010930047; two positions move vertically by only
  0.000119210 mm, with the same owner.
- Four centreline samples at stations 10.25, 14.25, 16.00 and 18.75
  have position identical and a normal-vector change no greater than
  0.00000009594. No panel or other collision geometry was moved.

Do not change the comparator or award path length for this candidate.
Next preserve the original native seam approach facet(s) selected at
s10 and keep the original hard shape in its slot, with a disjoint
approach collider rather than interleaving new faces into the same
original concave shape. The alternative must not overlap old collision
or introduce a depression/step at the approach-to-old-fade interface.
Run the same witness set, plus two-sided seam samples, after the change.
Only after exact support passes, an alternative outside stop is proved
and the retained end stop is checked should any temporary interior
panel retirement be tried, confined to an independently guarded test.

## Reproduce

Prepare the warmed exact checkout as the first W402 native test. Apply
the coordinated-join reproducer then the separate paired-witness
reproducer. Neither patch is in the default game.

```sh
git apply docs/breakwater-docks/qa/w402-coordinated-join-reproducer.patch
git apply docs/breakwater-docks/qa/w402-joined-pair-witness-reproducer.patch
W402_WITNESS=/tmp/w402-paired godot --headless --path . --disable-render-loop \
  --fixed-fps 60 -s tests/w402_join_paired_witness.gd
```

The candidate checkpoint printed at 148.177 s, the original wrote its
checkpoint at 270.131 s, and Godot exited 1 as expected from the exact
comparator. The compact marker is copied verbatim into the phase log
and formatted in the JSON. Compare owners, physical hit points, normals
and shape slot; face-ordinal-only changes are separately counted rather
than silently omitted. This is a source handoff, not native release or
playable connectivity approval.

The actual old emitted footprint puts the immediately incoming knot at
s9.96562, not s9.75. Preserve both original cut quads from s9.75 through
s9.96562 to s10.00, plus their native triangle buffers (not regenerated
Y), and weld a disjoint approach at the earlier s9.75 source ring.
The two raw witness files parsed fully after process exit, with no empty
hits. SHA-256: candidate
`23a2ea62c3ac23a464608b4a86ba358d4ac4d365ed6bf27b7b268fd0d4b3cb7f`;
original `954e586dfe6b2625ac3514d826ab9778f8f1070d45bc204da577cac9cf33eb77`.
