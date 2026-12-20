# J19 held three-arm preview: stock-rider seam replay

The actual declared preview mounted on pinned Godot 4.8. Its east,
north and south portals were crossed from both directions at offsets
−0.9 m, 0 m and +0.9 m (18 cases, starting near 2.24 m/s). All riders
crossed under their own stock controller with no missing native
floor, wheel probes or unrelated side collision. All three original
outer cap locations and all 30 cap rays remained exact.

Only **7/18** passed strict grounding. The other 11 recorded 49 ticks
with a false floor flag while the native floor was supported. No centre
line trial passed strictly. This is a stock controller/geometry
integration result for this fixture, not proof of the precise cause or
of phone readiness. Late unrelated art import warnings prevent a
clean full render/asset claim. No route or mileage credit.

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/j19_three_arm_stock_crossing.gd
```

Exit 1 reproduces the current real unmet rider gate; it must not be
suppressed to certify the join. Native geometry-only evidence remains
separate in `j19-three-arm-native.json`.
