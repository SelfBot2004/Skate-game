# N02 inboard kerb: horizontal repair does not solve the native weld

Both outer-kerb points can be moved inboard and attached to their source
edges in XZ. Synchronizing the kerb skin, back and cut trims only
0.00000352634 m² from the original footprint. No asphalt vertex or other
part changes. The emitted footprint still has zero holes, excess or cell
overlap, and all 856 guard checks retain their previous clearances (most
limiting K3-20 at 0.417633 m).

That is not a watertight XYZ cut. Across each original shared-edge segment,
the replay enumerated all 327,681 float32 Z positions in the exact local
exponent bin. Each edge has just 146 points that also give exact X and Y;
**none lies inside the kerb footprint**. The nearest inward literal XYZ
options are about 7.4 mm and 45.5 mm beyond the asphalt-side kerb edge.
The micrometre inboard anchors used by this footprint proposal need a
rounded Y, so they cannot serve as exact original-plane welds.

Keep the same original pavement and panel ownership. Any follow-up needs a
different single-owner boundary strategy, not tolerance relaxation or an
inward cut across the usable asphalt. This proposal was never mounted in
the full map. No asphalt metres or road approval.

```sh
godot --headless --path . --script tools/breakwater_qa/n02_inboard_emit.gd > /tmp/n02-emit.log
sed -n 's/^N02_INBOARD_EMIT //p' /tmp/n02-emit.log > /tmp/n02-base.json
/usr/bin/python3 -B tools/breakwater_qa/n02_inboard_exact_reanchor.py /tmp/n02-base.json docs/breakwater-docks/qa/n02-inboard-original-native.json --dump /tmp/n02-reanchor.json
/usr/bin/python3 -B tools/breakwater_qa/n02_inboard_footprint.py /tmp/n02-reanchor.json
```

[Exact anchor audit](n02-inboard-exact-reanchor.json) and
[separate projected replay](n02-inboard-reanchor-plan-ogr.json).
