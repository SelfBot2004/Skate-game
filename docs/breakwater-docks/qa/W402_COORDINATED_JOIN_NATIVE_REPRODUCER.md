# W402 held native join reproducer

This is an **unapplied diagnostic** for the asymmetrical west tie from
`W402_COORDINATED_JOIN_SCREEN.md`, based on `b80c3105e80b82ec0ff488d630ee5c18bdd0b4ca`.
The candidate retains the existing closures at both ends of the original
W402 strip, including its original inside start panel at s10.22.
The candidate reconstructs only the prefix up to s10 and copies the old
s10-and-later hard triangle vertices into the candidate arrays. The instrumented pass independently compares the serialized original and
retained vertex and station arrays. That equality is not proof of
identical native ray dictionaries, normals, or BVH selection.

Apply only in a disposable checkout:

```sh
git apply --check docs/breakwater-docks/qa/w402-coordinated-join-reproducer.patch
git apply docs/breakwater-docks/qa/w402-coordinated-join-reproducer.patch
WEST_WALK_FOOTPRINT=/tmp/w402-native.json godot --headless --path . \
  --disable-render-loop --fixed-fps 60 -s tests/w402_join_closed.gd
```

Use exact cached import sidecars and verify source assets; missing derived
textures from byte-identical GLBs must be hydrated before running. The
candidate harness extends the existing West Walk floor, kerb and panel
checks with 84 new deck samples (and a second-owner ray for every hit)
across the new approach and both sides of the s10 seam. An engine banner
is not a result; require the W402_JOIN marker and the emitted footprint.
The plan-only GDAL screen still reproduces byte-for-byte. The candidate
cannot be credited/opened without exact native source/support and old
stop comparison, emitted-footprint guard proof and an independently
approved swept outside panel; the current patch does not retire the
inside panel, register a path, or change the default game.

The 14:40 UK run reached the pinned engine banner after reusing the
verified import cache, but exited 124 at a 300 s external timeout.
It emitted no W402_JOIN marker and no footprint, so no native or OGR
candidate pass is claimed. Add load/enter-tree/ready phase checkpoints
and use a longer isolated mount before interpreting this as a geometry
failure. The first two cold-cache launches were invalid due to missing
asset sidecars/derived textures.

## Instrumented follow-up

Pinned Godot returned exit 0 in 145.567 s to physics ready (mount returned
at 138.774 s). All 11,691 assertions passed. All 1,120 retained triangles
across five region arrays have byte-identical native input vertex and
station coordinates. The 84 new deck rays hit and all 84 excluded-owner
rays found no competing soil/deck. W402 Lower retained all 28 original
panel rays; ordinary samples include 423 original pavement, 282 kerb
top/face, and 188 original native seam rays. The host retained 129 road
support controls; original road cut/stop polygons and all original
footway cap polygons compare exactly to the baseline witness.

The emitted audit checks 17 candidate quads, the exact original 56-quad
s10+ suffix, every unaffected footway and all 1,128 guards. Clearance
is .431049 m to the nearest existing road cut and .438784 m to the nearest
existing road cap. This is evidence for held geometry only; the original
inside panel remained installed. No mileage, movement, new outside
swept-stop, or paired original native ray dictionary claim.

```sh
/usr/bin/python3 -B tools/breakwater_qa/w402_join_emitted_audit.py /tmp/w402-native.json |
  cmp - docs/breakwater-docks/qa/w402-coordinated-join-emitted-audit.json
```
