# K7-02: stock rider crossed both joined seams

The existing 52.5 m joined floor now has end-to-end evidence across its
two interior seams. The unchanged SkateRider covered **46.30 m eastbound**
and **46.31 m westbound** in a 46.5 m target window, with **zero floor-loss
or off-deck ticks** across 3,340 sampled ticks at 60 Hz. Both runs hit the
three pavement owners in order and stayed within 28 mm of the intended
centre line. This is low-speed skating evidence (peaks 1.69 and 1.68 m/s),
not pedestrian behaviour, high-speed tests, or approval for the whole K7 route.

The test cold-mounted K702InteriorJoinClosedQA and used 24 successful capsule
sweeps on two test-only physical stops, 12 before and 12 after temporarily
disabling the two inside panels. Both original outside panels remained
active. The same four original panel nodes, collision layers, transforms,
and box dimensions were then rechecked and restored exactly; only then
were the temporary stops removed. The test also rechecked the original
80 road hold footprints. No original scene resource was saved or modified.

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/k702_guarded_stock_traverse.gd
```

[181 engine checks, zero failures](k702-guarded-stock-traverse.json).
The default closed preview is unchanged, no road or route opened, and no
mileage or Android performance claim comes from this test.
