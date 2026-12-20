# B03 immutable-shape seam screen

The 12 actual source triangles were replayed at the unchanged 11 original
protected stations, including both named witnesses. The original and clipped
single-shape controls reproduced the published centre and ±2 mm signatures.
Independent concave shapes (within one static body) were then made from:

| Layout | Exact original centres | Changed bilateral signatures vs rejected cutter |
| --- | ---: | ---: |
| Uncut faces in shape 0, cut facets in shape 1 | 0/11 | 0/22 |
| Cut facets in shape 0, uncut faces in shape 1 | 0/11 | 0/22 |
| Separate shape for each original face and its replacement facets | 0/11 | 0/22 |

The named centres at (-195.991170, -37.371924) and
(-195.027603, -36.396591) retain +0.001907 mm and -0.001907 mm height
deltas respectively, and both retain nonidentical normals. All three
variants give the same signatures at those centres. Separating shapes
without different support geometry is not an accepted fix; a larger protected
partition would need to preserve actual candidate-side source facets around
the boundary, not just collect already-uncut faces into a separate shape.
No full replay, apron, road credit, or access change.

Reproduce using the plan and replacement commands in
[N05_B03_NATIVE_EDGE_KERNEL.md](N05_B03_NATIVE_EDGE_KERNEL.md); change only
the script path in the final command to `n05_b03_immutable_edge_kernel.gd`.
Expect the `B03_IMMUTABLE_EDGE` JSON payload in
[n05-b03-immutable-edge-kernel.json](n05-b03-immutable-edge-kernel.json).
