# Central warehouse fascia marks (B06)

Open `B06WarehouseFrontageQA.tscn` to opt into the original B06
visual placements on the existing Premade Pass 4 map. The six enamel
loading-bay ID plates follow the actual B06 south shutter centers; the
single dark steel nameboard sits on the north upper wall. The geometry
and lettering are authored in project source with Godot primitives
and built-in font. There are no new third-party meshes, external
textures, plug-ins, or runtime dependencies.

The module requires the exact B06 architecture source, north/south
walls, and original east closed preview door. It declines displaced
instances. All signs are overhead and project no more than 45 mm
from their named existing facade. They contain no collision, navigation
links, doors or new skating features. Existing shutters, eaves, roads,
barriers and routes are not touched. Thin source geometry is preferable
to a custom high-poly mesh for these fittings.

Compact testing instantiates the actual architecture fixture, compares
original wall and closed door ray signatures before/after, then checks
the mounted geometry against registered road/path/stunt guards using
GDAL. This is not a full-host, Android, render-performance or access
certification.

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/b06_warehouse_marks_compact.gd |
  sed -n 's/^B06_MARKS //p' |
  /usr/bin/python3 -B tools/breakwater_qa/b06_warehouse_marks_screen.py |
  cmp - docs/breakwater-docks/qa/b06-warehouse-marks-native.json
```
