# J08: assembled full-map road and pavement collision gate

The opt-in held Godot host passed the assembled collision test with no
engine/script errors. All **720** downstream road and pavement rays hit
their intended owner: 304 on hard road/kerb/footway, 48 on the right
wedge and 368 on the left/terminal shoulder. Their maximum height
residuals were 0.004054, 0.001222 and 0.002921 mm respectively. All 98
archived exterior hit positions, surface normals and owner labels
match before and after. All 90 original cap records and 42 original
panel ray signatures stayed exact. The new outer test stop passed all
42 of its separate rays; no existing barrier was removed.

The test verifies original runtime ordinals, preserving 34,574 literal
macro faces outside the 13 replaced faces. Only 84 original terminal
apron triangles are removed from the upstream road mesh; every other
road part remains exact. The downstream carriageway is in its own
test collision slot, not inserted into the original one. Projected
checks show zero overlap of the new road with the retained upstream
road, retained old upstream apron or compact macro faces. See the
[projected preflight](j08-native-full-soft-preflight.json) and
[full native log result](j08-native-full-soft-replay.json).
An [exact edge-height audit](j08-native-full-soft-edge-audit.json)
also found zero height differences at all 180 endpoints of 90
shared projected edges, across the soft, hard, macro, right and
upstream owners.

This is a collision gate only. Neither the default dockyard nor its
assets are changed. Stock-rider QA, visible surfaces, seamless open
travel and Android remain untested by this pass; no metre credit.

## Reproduce in an isolated copy

Use pinned Godot 4.8 stable build 6b1d9928d, fixed 60 Hz. Generate the old
corner and compact input as in [the earlier macro-only gate](J08_FULL_HELD_MACRO_SPLICE.md).
The original road extractor uses the historical
`j08-source-face-witness-reproducer.patch` for the trial constructor in
a disposable copy only. Generate the native road markers first, then
write the exact upstream output to a separate scratch file. The small
archived station row and packed footprint are tracked.

```sh
q=docs/breakwater-docks/qa
godot --headless --path . --disable-render-loop --fixed-fps 60 \
 -s tests/j08_native_road_mesh.gd >/tmp/j08-road-export.log
sed -n 's/^J08_FULL_ROAD_METRIC //p' /tmp/j08-road-export.log >/tmp/j08-road-mesh.json
sed -n 's/^J08_NATIVE_UPSTREAM //p' /tmp/j08-road-export.log >/tmp/j08-upstream.json
/usr/bin/python3 -B tools/breakwater_qa/j08_soft_world.py "$q" \
 --compact /tmp/j08-native-plane-compact-input.json --road-mesh /tmp/j08-road-mesh.json \
 --corner-json /tmp/j08-corner.json --upstream /tmp/j08-upstream.json \
 >/tmp/j08-combined-full.json
/usr/bin/python3 -B tools/breakwater_qa/j08_full_partition_preflight.py /tmp/j08-combined-full.json
/usr/bin/python3 -B tools/breakwater_qa/j08_packed_edge_audit.py /tmp/j08-combined-full.json
J08_FULL_SOFT_CANDIDATE=/tmp/j08-combined-full.json godot --headless --path . \
 --disable-render-loop --fixed-fps 60 -s tests/j08_full_held_soft_gate.gd
```

The exact load payload used for this replay has SHA-256
`45763ea84aeed9fdeae0eb8b7c8e5b897bbd3c3c2b9d0feefe0dab2b584f2eef`.
The actively assembled test only writes scratch JSON, not game files.
