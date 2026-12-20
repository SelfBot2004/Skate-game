# Ship Out stock speed-envelope trial (opt-in reproducer)

After the two successful 1.15 m/s target runs, this opt-in patch adds four
different input-only trials: 0.85 and 1.70 m/s target, in both directions.
The original target survives for the existing entry point. Steering,
throttle clamp, 600-tick budget, 0.20 m finish tolerance, zero floor-loss
and off-deck limits, stock scene and fixed 60 Hz settings are unchanged.
The result records peak actual speed per trial; use those peaks to judge
whether the requested speeds were exercised, not just the setpoints.
Existing outer-panel sweeps bracket the temporary test-only inside-panel
disable, and both inner layers must be confirmed restored before exit.

```sh
git apply --check docs/breakwater-docks/qa/shipout-stock-envelope-reproducer.patch
git apply docs/breakwater-docks/qa/shipout-stock-envelope-reproducer.patch
godot --headless --path . --check-only -s tests/shipout_stock_envelope.gd
timeout 600 godot --headless --path . --fixed-fps 60 --disable-render-loop \
  -s tests/shipout_stock_envelope.gd -- --full-host
```

Pinned Godot 4.8.stable.official.6b1d9928d check-only and actual full
mount exited 0 on `42f04ec2213b62f9a471579699214c034c32f762` plus patch.
The [native replay](shipout-stock-envelope-native.json) passed all 433
checks, retained all 80 road caps and passed 12 capsule outer stops.
Both inner panels were restored. Stock riders passed all four directions/
target combinations with zero floor loss or off-deck steps. Achieved
speed peaks were 0.828/0.836 and 1.677/1.685 m/s. This proves only these
scripted trials; it is not an unrestricted speed limit or route opening.
No metre credit, default scene change, or production patch application.
