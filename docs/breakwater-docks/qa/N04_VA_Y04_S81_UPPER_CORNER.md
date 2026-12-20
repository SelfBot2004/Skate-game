# N04 s81 upper oblique corner, 2D draft

The extended native source supports a non-zigzag upper return that the shorter
window could not display. Pin the original hard walk vertex
(-79.58267211914, 222.64646911621), route via (-79.77, 224.35), then
(-80.65, 224.35) on the macro return. Close to the existing central design
at z222.64646911621. Both 3D endpoints of this transverse seam exactly equal
the original middle draft row. No live terrain, gate, cap or pedestrian
route was modified.

The OGR/SciPy construction produces 512 vertices and 1,008 triangles
covering 1.658666593 m² with fixed original boundary heights. Source edge
peak 3.084370%; draft true 2D peak 3.536506%; packed Godot float32 projection
3.536950%. No degenerate float32 faces, no original hard or cap overlap,
and no unsupported area under the upper patch. The full reference ring
uses original native planes; it is not an isolated wedge placed on top
of the existing mesh. The runtime still requires one-owner face
subtraction, boundary verification and the mounted keepout tests.

```sh
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_upper_corner.py |
  cmp - docs/breakwater-docks/qa/n04-va-y04-s81-upper-corner.json
```
