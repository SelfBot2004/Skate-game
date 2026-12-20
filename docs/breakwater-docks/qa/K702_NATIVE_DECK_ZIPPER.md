# K7-02 basin connection: native deck component passes

Both endpoint meshes are now measured in their own unchanged original
Godot scenes. The west uses the [three actual basin points](K702_BASIN_ORIGINAL_NATIVE_CAPTURE.md);
the east original leaf supplies five hard deck points plus 11 kerb/footing
points, 32 incident native triangles and 12 vertical sub-deck end faces.
All four local original corridor panels blocked 24 named rays; the 80
existing road holds were unchanged. This is not a co-mount of the two
different N08 road owners.

The new **3.613 m** long, **3.5 m** clear deck element uses an unequal
strip connection: three literal vertices on one edge and five on the
other, with no resampling of either original hard edge. It has **156
triangles**, **12.645523 m²** of exact projected area, no duplicate
faces, no holes or excess, and **2.098% peak combined grade**. A separate
compact Godot mount of the deck and exact existing approaches passed
**307 checks**: 288 candidate support rays, 36 ray strikes comparing both
sides of the two seams, and the face count. Maximum deck height residual
was 0.000156 mm. This proves the deck shape and seams only.

No candidate kerbs or terrain changes have been installed. A co-mount must
use a single source owner for the original basin fade, retain 12 old
corridor end faces unless independently justified, resolve the incompatible
N08 parent footprints without touching either existing map, and verify the
exact surrounding terrain and guards. **No credited metres or new gameplay
connection yet.**

Reproduce from the source root with GDAL and the pinned Godot 4.8:

```sh
K702_CORRIDOR_SOURCE_OUT=/tmp/k702-corridor-raw.json godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/diagnostics/k702_corridor_native_source_capture.gd
/usr/bin/python3 -B tools/breakwater_qa/k702_basin_original_source_reduce.py --corridor /tmp/k702-corridor-raw.json
d=$(mktemp -d)
export K702_BASIN="$PWD/docs/breakwater-docks/qa/k702-basin-original-native.json"
export K702_CORRIDOR="$PWD/docs/breakwater-docks/qa/k702-corridor-original-native.json"
export K702_ZIPPER="$d/zipper.json"
/usr/bin/python3 -B tools/breakwater_qa/k702_native_deck_zipper.py "$K702_BASIN" "$K702_CORRIDOR" > "$K702_ZIPPER"
printf 'config_version=5\n[physics]\n3d/physics_engine="GodotPhysics3D"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$d/project.godot"
cp tests/diagnostics/k702_deck_zipper_compact.gd "$d/probe.gd"
godot --headless --disable-render-loop --fixed-fps 60 --path "$d" -s probe.gd
```

[Actual corridor endpoint source](k702-corridor-original-native.json) and
[packed deck/compact runtime result](k702-native-deck-zipper.json).
