# E05 proposed sidewalk and PC18 apron: one packed edge

Both proposed meshes share 71 literal binary32 vertices along a
4.081665 m edge, with zero positive projected overlap. The
349-face sidewalk and 22,120-face apron peak at 4.422443% and
5.023725% respectively. No old s31 pavement or physical closure is edited.

Native compact Godot tested both real collision bodies: 67,828 checks,
22,469 exact owner/sole-floor face samples, and 210 pairs of supported
points two millimetres to each side of the shared edge. Maximum side
height residual was 0.033498 mm. This only resolves the join of two
**new proposed** surfaces. The original macro-terrain attach and
stock-rider clearance remain unresolved; no map integration or credit.

Blender 4.3.2 with cached 3D Print Toolbox 1.5.0 independently tested
both generated surfaces. It found zero edge/face degeneracies, zero
intersecting faces, and zero wrong adjacency edges. Its non-manifold
report identifies exactly the intentional perimeter rings (351
sidewalk edges and 456 apron edges), not unexpected openings.
No automatic repair, material, Blender preferences or collision change.

```sh
q=tools/breakwater_qa
/usr/bin/python3 -B "$q/e05_pc18_shared_sidewalk.py" --payload /tmp/e05-packed-seam.json
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s "$q/e05_pc18_shared_sidewalk_compact.gd" -- /tmp/e05-packed-seam.json
blender -b --factory-startup -t 2 --python-exit-code 1 \
  -P "$q/blender_print3d_held_seam.py" -- /tmp/e05-packed-seam.json \
  /path/to/audited/print3d_toolbox-1.5.0.zip
```
