# W402 existing normal-load modes: compact rejection

Basis 35cef13, same held-mouth and exact original macro compact fixture as the earlier native/flat stock proof. Uses the existing experimental E03 normal-load implementations unchanged. The tiny W402 adapter subclasses the pinned stock rider for the typed test harness, and carries over the candidate physics method from the existing generator. No full map was mounted; no actual stock script, production physics, hold, or geometry changed.

| Diagnostic mode | Exact W402 uphill failures at 1.1 / 2.2 / 3.3 m/s | Downhill | Existing 12 release controls |
|---|---|---|---|
| Stock | 7 / 9 / 6 | 0 / 0 / 0 | Existing reference |
| Broad normal load, default snap | 0 / 0 / 0 | 0 / 0 / 0 | **Changed both no-input convex crests** |
| Broad normal load, minimum snap | 0 / 0 / 0 | 0 / 0 / 0 | **Changed both no-input convex crests** |
| Shallow witness | 8 / 7 / 7 | 0 / 0 / 0 | All measured release fields exactly unchanged |

All 24 treatments at fixed 60 Hz reached commanded speed, used the proper native support, rolled to a controlled stop and had no wall or off-swath frames. Both broad modes change the crest release from 48 to 47 airborne ticks and delay its position about 151.3 mm in each direction, despite still landing. All 10 input ollie controls are unchanged. The shallow mode preserves all release controls but does not fix strict uphill grounding. **Reject all three**; no source change, route approval, mileage or threshold waiver.

## Replay

Generate the exact original W402 compact input as in W402_WIDE_PATCH_COMPACT.md in a disposable warmed checkout, then run:

```sh
python3 tools/breakwater_qa/e03_normal_probe_prepare.py
python3 tools/breakwater_qa/w402_existing_normal_load_adapter.py
W402_WIDE_FIXTURE=/tmp/w402-wide-fixture.json W402_NORMAL_LOAD_REPORT=/tmp/w402-load.json \
 godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/diagnostics/w402_normal_load_modes.gd
E03_BLEND_RELEASE=1 godot --headless --path . --disable-render-loop --fixed-fps 60 \
 -s tests/diagnostics/e03_stock_release_controls.gd
# Each of the three mode labels above is an implementation label in the JSON;
# use normal_load_default_snap, normal_load_min_snap_margin or normal_load_shallow_witness.
E03_BLEND_RELEASE=1 E03_NORMAL_MODE=normal_load_default_snap godot --headless --path . \
 --disable-render-loop --fixed-fps 60 -s tests/diagnostics/e03_load_release.gd
```

The release comparison uses all result fields, not merely whether the existing acceptance boolean passes. The compact mode test's process exit confirms its 60-Hz run, not that a mode was approved. Generated scripts and fixture intermediates are disposable; only report JSON and the minimal reproducer belong in the handoff.
