# J08 complete affected macro source window

Read-only original host export on b80c3105, pinned Godot 4.8.6b1d9928d,
fixed 60 Hz, exited 0. Unlike B03's separate tiled arrangements, this
J08 baseline has one original MacroFormationCollision shape. Its
34,587 ordered native entries contain 46 source triangles whose XZ
bounds intersect the full exposed native cut plus protected witness
window. Local and world source coordinates match in all selected faces.

The request derives the exact 13 remaining exterior differences and
the 14 downstream quads from the two independent held host snapshots.
The OGR cutter unions those quads and subtracts once per original
source triangle. It keeps 28 selected faces verbatim and replaces
18 by 39 float32 triangles in the offline *plan*. The full unified
cutter is 43.988539373 m²; 33.519687661 m² is actually removed from
the already cut original macro. All 13 exterior witnesses project
onto the same unique supporting original ordinal after clipping
(31767, 31768 or 33082); those three all require partial clipping.
This is not evidence of a bit-identical native height or normal.

The uninstalled plan remains rejected for a replacement: one float32
degenerate and 0.000015828909 m² of float32 cutter overlap remain.
Repair the shared projected cut vertices conservatively, prove no hole
or overlap against the new owner, and replay affected native support
with all unchanged original arrays before considering a full join.
No cap, road or route changed.

```sh
q=docs/breakwater-docks/qa
/usr/bin/python3 tools/breakwater_qa/j08_macro_source_request.py \
 "$q/j08-independent-candidate-native.json" "$q/j08-independent-baseline-native.json" \
 > /tmp/j08-macro-request.json
J08_MACRO_REQUEST=/tmp/j08-macro-request.json J08_MACRO_EXPORT=/tmp/j08-macro-source.json \
 timeout 400s godot --headless --path . --disable-render-loop --fixed-fps 60 \
 -s tests/j08_macro_source_export.gd
/usr/bin/python3 tools/breakwater_qa/j08_macro_source_cut.py \
 /tmp/j08-macro-request.json /tmp/j08-macro-source.json
```
