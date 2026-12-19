# E03 and E06 street verge previews

Open either `BreakwaterR74E03ServiceVergeQA.tscn` or
`BreakwaterR74E06ServiceVergeQA.tscn` individually. Each inherits its
own existing road QA terrain and caps; do not nest one preview in the other
or load them into the whole-district scene on top of its terrain.

Each adds six premade placements: two pedestrian lamps (A285), two
litter bins (A141), a recessed linear drain casting (A013), and an
inspection cover (A015), from the R7 asset register. They are on verge
faces rather than in the workshop interiors, active carriageway,
footways, stock skate lines or held junctions. Geometry/collision of
the existing road and all holds are unchanged. Lamps and bins have
four simple body colliders per route; cover and channel meshes are
non-solid details, at sampled native grade. No lighting logic, utility
simulation, signals or closures are altered, and none becomes traffic
or playable access. See [source credits](../../../../art/bd04/roadside/service_verges/CREDITS.md).

## Evidence

- [E03](../../../../docs/breakwater-docks/qa/e03-service-verge-native.json): 1,030 native checks, 651 retained shapes, 778 layout controls. Minimum pavement setback 0.867 m.
- [E06](../../../../docs/breakwater-docks/qa/e06-service-verge-native.json): 935 native checks, 651 retained shapes, 771 layout controls. Minimum pavement setback 0.746 m.

Both gates verified the original two caps and collision fingerprints,
actual textured source meshes, six placed props and no unexpected
pavement ray hits. The E06 channel initially missed its 0.40 m setback
screen at 0.376 m, so it was moved outward by 0.37 m and rechecked.
These are art-placement checks, not ride or access approvals.

## Reproduce

```sh
godot --headless --editor --import --path . --quit
for road in e03 e06; do
  VERGE_FURNITURE_NATIVE="/tmp/$road-verge-foot.json" godot --headless \
    --disable-render-loop --fixed-fps 60 --path . \
    -s tests/service_verge_furniture_gate.gd -- "--$road" >"/tmp/$road-verge-native.log"
  /usr/bin/python3 tools/breakwater_qa/service_verge_furniture_layout.py \
    "/tmp/$road-verge-native.log" "/tmp/$road-verge-foot.json"
done
```
