# N04 / VA-Y04: bounded macro-only feather in the actual held district

Open `N04VAY04HeldMacroEdgeQA.tscn` after importing the project with pinned
Godot 4.8. This opt-in scene inherits the genuine N04/Y05 review district
with the real Y04 locked gate, existing VA asphalt, and all six existing
N04 holds. It does not alter default scenes, routes, gate logic, or APKs.

The test installs just **3.171455 m** of the reviewed return ramp (ramp 1,
zero-based rows 1–12). The sample has the full **1.80 m** central strip and
a **120 mm** terrain feather around the chosen piece, slope at most
**0.6464%**. It is an isolated construction transition, **not a portal
tie, connected walk or credited road/path metre**. GDAL/OGR rejected
intersections with original road/kerb/verge/terrain skirts and the VA
corridor rather than adding a second floor, with closest exact N04
clearance 0.2110 m, VA clearance 0.7915 m and protected lamp L-N04-03
clearance 0.4940 m, out of 850 screened names.

The script requires the existing road, gate and holds ready, then checks
every new triangle centroid against the original native macro owner.
It partitions only nearby existing macro triangles; on area imbalance or
wrong owner the original shape is not assigned a new mesh. On success a
single retained `MacroFormationCollision` body receives the replacement
triangles, not an overlay collider. In the real mounted scene, the shape
removed **6.955474 m²** versus the exact plan **6.955478 m²**. All but
30 of 25,855 old macro triangles were copied untouched. Across 545 checks,
630 non-macro collision signatures stayed identical, including ten gated
rays and twelve held-panel rays before and after. All 156 interior and
114 two-sided 6 mm rim samples hit the same macro owner, with worst rim
height change **0.033051 mm**.

The work made no assumption about the earlier mixed-owner portion. Do
not extend this method to those edges unchanged: the exact mounted cut
bound still calls for separate skirts and west verge subtraction, a
feather that explicitly protects the original kerbs/VA, and full
end-to-end route/gate/rider validation. This is a headless native test,
not a rendered or Android acceptance.

## Reproduce

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/n04_va_y04_macro_edge_source.gd | sed -n 's/^SOURCE //p' >/tmp/n04-edge-source.json
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_macro_edge.py /tmp/n04-edge-source.json --verify
godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/n04_va_y04_macro_edge_gate.gd
```
