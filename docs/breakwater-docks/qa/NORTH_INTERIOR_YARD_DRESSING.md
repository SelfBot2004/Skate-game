# North interior storage and inspection pockets (opt-in visual preview)

Y01 retains both outbound consignment/turning areas and the legacy staged freight. Y02 retains the existing reefer, pallet-rack and other freight arrangements plus the eastern lane. Twelve hand-authored grouped returnable-crate and twistlock-inspection placements reuse two tracked CC0 source meshes. A162 is assigned only to the actual twistlock bin; the Poly Haven crate is recorded as supplemental, not as a fictional registry match. Both files must match the tracked source manifest hash. No download, asset replacement, automatic scatter, geometry rescale, or new runtime add-on.

The compact Godot 4.8 Compatibility runner imports both native source GLBs, checks all 24 model instances, bottom anchoring to original surveyed grid samples, duplicate installation refusal and zero collision objects. It emits the actual transformed 2D bounding boxes. GDAL/OGR then checks these conservative footprints against both earlier freight placements, the protected traffic/crossing/stunt/service set, the existing no-storage areas, and the parallel A151 groups. This is a compact visual-only addition, not a full Godot scene mount, traffic/walkability certification, render inspection or game/Android approval. The normal route and world scenes remain untouched.

Replay after importing these paths into an isolated checkout:
```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/north_interior_yard_compact.gd
/usr/bin/python3 -B tools/breakwater_qa/north_interior_yard_clearance.py \
 examples/breakwater_r74/north_interior_yard/placements.json \
 docs/breakwater-docks/qa/north-interior-yard-native.json
```
