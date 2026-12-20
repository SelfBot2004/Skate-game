# Ship Out guarded stock-rider trial

The actual full opt-in Ship Out host passed all **430 checks** using
the unmodified stock SkateRider. Approach steering and throttle are
scripted inputs; no floor-snap, controller, pose or velocity override
is made after each spawn. The two directions took 346 and 343 fixed
physics ticks, with zero floor-loss and zero off-deck ticks. The rider
reached within 0.1831 m and 0.1925 m of the two 0.20 m targets.

Twelve outside capsule stops passed before and after the inside panels
were disabled in the test instance. All 80 inherited road caps remained
in place, and both inside panels were restored at the end. This test
does not open the route, alter any default scene, add credited length,
or establish mobile performance or arbitrary-rider safety.

The phased replay built against `c95e670ddf65d1da4f12a5c9c29f1466807df258`
ended with exit 0. Scene resource load was about 8.1 s and synchronous
enter-tree work about 68.0 s. The adjacent historical patch records the
earlier 420 s timeout; do not apply it to this qualified version.

```sh
timeout 600 godot --headless --path . --fixed-fps 60 --disable-render-loop \
  -s tests/shipout_stock_traverse.gd -- --full-host
```

See the [native result and phase timings](shipout-stock-traverse-native.json).
