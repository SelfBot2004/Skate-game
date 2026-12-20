# N04 s81 lower oblique corner, 2D design

Construct an actual triangular grade design between the measured lower oblique
lock, original hard-walk edge, x=-80.65 macro edge and the transverse profile
at z221.040176391602 on the prior middle draft. Grade constraints use 32
directional inequalities and fix the old source-plane heights wherever the
rim is owned. Verify the true Euclidean gradient in every output triangle
after solving, not only the 32 projections. This is isolated OGR/SciPy
engineering evidence, not a game dependency or a mounted weld.

* 192 vertices, 355 triangles, 27 boundary points. The 0.690120373 m²
  mesh covers the entire double-plan footprint. Maximum true grade 5.203194%.
* Double projection intersects neither protected hard footway nor cap.
* Native float32 projection has no degenerate triangles, touches no cap,
  and peaks at 5.203408%; it does overlap the original hard footprint by
  6.4233e-8 m² (unaccepted). Endpoints sharing the same float32 coordinate
  are deduplicated, not silently emitted as degenerate triangles.
* A 0.99961 µm section of the x=-80.65 rim between original macro faces 20
  and 19 remains explicitly unowned in projection; the draft bridges it in
  design but does not prove actual collision or exact outside witnesses.

The stricter `--native-hard-pins` alternative moves the hard endpoint
to the exact original vertex (-79.7033920288086, 220.650054931641), uses
the exact opposite handoff vertex at z221.148773193359, and takes the
diagonal to (-80.65, 220.01). In the draft 216 vertices and 400 triangles
cover 0.782551653 m², peak grade 5.016422% (float32 5.016647%), cap overlap
zero in both formats, and float32 hard intersection is reduced to
1.32e-23 m² (OGR numerical residue, no native coverage claim). No
degenerate triangles. This is the better candidate; the 0.99961 µm old
macro rim gap and upper corner limitations are unchanged.

The lower corner now meets the grade target for an independently triangulated
draft. The hard-edge float32 discrepancy, lower macro support and unresolved
upper corner still require ownership and native proof. Keep the surveyed
hard walk, original gate and six holds unchanged. No collision was installed,
no route opened and no mileage earned.

Reproduced with system SciPy 1.15.3:

```sh
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_lower_corner.py |
  cmp - docs/breakwater-docks/qa/n04-va-y04-s81-lower-corner.json
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_lower_corner.py --native-hard-pins |
  cmp - docs/breakwater-docks/qa/n04-va-y04-s81-lower-corner-native-pins.json
```
