# Freight district review (closed only)
From a clean Godot 4.8 project with the combined FreightDistrict QA candidate,
run the normal editor import first. The scene gate opens the real candidate,
checks each named feature and retains one macro collider, one architecture
owner, old bowl closure, locked workshop and no automatic rider. It then
presses the actual UI to confirm the original Ramp Lab → Dock practice →
Ramp Lab trip without loading the private features. Geometry/rides use
independent tests. A passed scene gate does not open any access.

```sh
scene=res://examples/breakwater_r74/BreakwaterR74FreightDistrictQA.tscn
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  --script tests/breakwater_r74_freight_review_gate.gd -- \
  "$scene" district 'Held W6' LU02DispatchDressing LU02FreightPadPaving Y04ScaffoldStaging Y04WorkMarkings
```

The offline illustration uses rendered native Godot vertices, UVs and supported
model albedo with representative matte ground instead of project shaders; it
cannot establish lighting, hardware quality or native gameplay. For each view,
export into its own directory so names of the copied albedos don't collide.
Then use its matching JSON camera. Image crops are:
- freight: `-478 -28 -437 12`
- scaffold: `-137 202 -104 229`
- footway: `-160 -64 -106 -20`
- stock: `-135 236 -91 255`

Example:
```sh
tool=tools/breakwater_qa
out="$(mktemp -d)"
mkdir -p "$out/freight"
godot --headless --path . --disable-render-loop \
  --script "$tool/export_freight_review_geometry.gd" -- "$scene" "$out/freight/actual.ndjson" -478 -28 -437 12
blender -b -t 4 -P "$tool/render_freight_review.py" -- \
  "$out/freight/actual.ndjson" "$PWD/$tool/camera-freight.json" "$out/freight"
cp "$out/freight/freight.png" "$out/"
# Repeat for scaffold, footway and stock, then:
python "$tool/label_freight_review.py" "$out"
```
