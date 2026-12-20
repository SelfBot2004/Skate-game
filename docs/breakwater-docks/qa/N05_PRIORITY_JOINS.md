# Route priority, N05 approaches, and repeatable kerb authoring

The plan graph ranks J12, J13, J14, J16, J22, J24 and J25 as ties:
each is the only planned connection for one road, so omitting any one
cuts 21 road pairs in the plan. This does not imply connected gameplay.
Published preview caps stay in place, including at J22, J24 and J25.

On N05, GDAL shows that **asphalt alone** crosses the held PC48 footprint
for J12 (8.2524 m²) and the PC51 footprint for J13 (16.2451 m²); deleting
the pavements cannot solve either join. The J12 positive-side formation
would also cut across the lamp reservation. The J13 negative-side
formation overlaps the lamp and W6-P04. Design each junction and crossing
as a single shared surface rather than treating it as a separate road
extension. Keep the stops, lighting, landing and pedestrian space protected.
No edits, opening, geometry mileage or stock-rider credit.

Use Blender's native Curve to Mesh for straight constant-profile **visual**
sections. The isolated smoke test uses four E05 s31 source pins and generates
eight vertices and three quads; both synthetic end rings agree within
0.000124 mm. The surveyed taper is up to 97.219 mm different and still
requires an explicit profile and collision checks. No new plugin dependency.

```sh
/usr/bin/python3 -B tools/breakwater_qa/survey_route_priority.py
/usr/bin/python3 -B tools/breakwater_qa/n05_j12_j13_approach_screen.py
blender -b --factory-startup -t 2 --python-exit-code 1 \
  -P tools/breakwater_qa/blender_held_kerb_preview.py -- \
  docs/breakwater-docks/qa/e05-pc18-terminal-source.json
```
