# B03 source-plane precision screen

Pinned Godot replay of the 12 actual local faces reproduced the published
original and rejected cutter controls. All 42 variants preserve the exact
binary32 XZ footprint, triangle winding, and original vertex heights. This
is a compact no-apron test, not the full mounted exterior gate.

- Recomputing height at the binary32 XZ coordinate changes only one of
  1,113 emitted facet vertex entries by one Y ULP (0.0000596 mm), restores
  none of the 11 centres and changes none of the 22 bilateral signatures.
- Directed Y rounding and cyclic vertex reorderings restore at most one
  centre, the x=-195 / z=-40 shared endpoint.
- A cyclic offset of two, restricted to replacement facets from face 4418
  incident to that endpoint, restores the endpoint with no coordinate
  changes but changes eight bilateral signatures. Thus even reordering
  unchanged geometry can change observed hits. Do not carry this variant
  into the full mount as a fix.
- Neither named original height+normal signature returns in any variant.
  Keep both original witnesses and all original thresholds. The next
  candidate needs distinct cut topology with preserved exterior support,
  rather than broad Y rounding or vertex ordering.

Reproduce the plan and replacement commands in
[N05_B03_NATIVE_EDGE_KERNEL.md](N05_B03_NATIVE_EDGE_KERNEL.md), then:

```sh
/usr/bin/python3 -B "$q/n05_b03_source_plane_precision.py" /tmp/b03-repl.json \
  >/tmp/b03-precision-variants.json
godot --headless --path . --fixed-fps 60 --disable-render-loop \
  -s "$q/n05_b03_source_plane_precision.gd" -- "$q/n05-b03-full-source-export.json" \
  /tmp/b03-repl.json "$q/n05-b03-full-source-replay-native.json" \
  /tmp/b03-precision-variants.json
```

Raw results: [native JSON](n05-b03-source-plane-precision-native.json).
