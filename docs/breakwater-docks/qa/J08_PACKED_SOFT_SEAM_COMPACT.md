# J08 native station seam: combined compact footway

The original compact cutter used a straight chord across the s394.25
station. The archived native station row contains 15 packed points.
Using that row as the exact common boundary resolves nine
unrepresentable projected intersections without moving hard
carriageway, kerb or apron vertices. The small projected boundary
difference is 0.000019862 m² and has zero area overlap with original
macro terrain. The revised 46 soft faces have zero packed holes,
excess, pair overlap, old road overlap and released macro overlap.

The compact 60 Hz Godot replay matched 42 exact original terrain
contacts and passed 48 right-wedge and **368 left/terminal complex**
native ownership rays. Left/terminal surface heights agree within
0.002921 mm. Two new left pins derive from the retained local feather
plane; one mutable right boundary node was matched to its macro height
by two float32 ULP. Hard vertices, full map, and existing stops were
not edited. Combined full-map road and rider checks remain separate.

The packed station row and projected triangles are archived inputs.
Generate the old compact and native road meshes as in
[J08_FULL_HELD_MACRO_SPLICE.md](J08_FULL_HELD_MACRO_SPLICE.md), then:

```sh
q=docs/breakwater-docks/qa
/usr/bin/python3 -B tools/breakwater_qa/j08_soft_world.py "$q" \
 --compact /tmp/j08-native-plane-compact-input.json --road-mesh /tmp/j08-road-mesh.json \
 >/tmp/j08-soft.json
J08_SOFT_PLAN=/tmp/j08-soft.json godot --headless --path . \
 --disable-render-loop --fixed-fps 60 -s tests/j08_soft_world_gate.gd
```
