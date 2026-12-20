# J08: stock rider in the held assembled road pocket

Fixed 60 Hz, pinned Godot 4.8.6b1d9928d. This tests the separate 4 m
closed pocket using the exact full collision fixture, not the wider
6 m coast protocol. Use three lateral positions at 2.24 and 4.15 m/s,
in both directions. The default map, actual rider and original caps
remain unchanged.

All 12 trials contacted the named end barrier and came to grounded
stops. All six toward higher chainage passed strictly, stopping
0.491–0.501 m from the seam. All six toward lower chainage failed the
unchanged 0.200 m stop-margin gate: they stopped 0.169–0.171 m from the
seam. In **five** of those six runs, the rider also briefly lost
grounded status on one tick next to the original cap despite the same
carriageway directly underneath. No run had a wrong floor owner, wrong
wall, missing wheel ray or a wheel gap over 5 mm. The two failures
(short stopping margin and floor flag) are separate, and neither
threshold was relaxed. The [fixed-cap geometry audit](j08-native-original-hold-feasibility.json)
calculates the capsule-centre margin at all 15 native seam pins.
The best possible planar stop remains about 30.2 mm short of the
200 mm rule, so giving the rider a longer run-up cannot fix this
original endpoint.

Four old-pocket no-input/ollie A/B traces matched exactly. Both affected
pocket ollies rose about 1.21 m, spent 59 ticks in the air and landed
on the named surface. The full collision checks independently stayed
intact: 98 exact inherited contacts, 304 hard rays plus 416 shoulder
rays, all 90 original cap records unchanged and all 42 new panel rays.
The combined stock gate therefore exits 1, while the prior collision-only
gate remains a pass. No route was opened and no road-length credit
was added.

After constructing the same exact fixture as in
[J08_COMBINED_HELD_SOFT.md](J08_COMBINED_HELD_SOFT.md), run in a warmed
disposable copy:
```sh
J08_FULL_SOFT_CANDIDATE=/tmp/j08-combined-full.json godot --headless --path . \
 --disable-render-loop --fixed-fps 60 -s tests/j08_full_held_soft_stock_gate.gd
```

See the [native rider](j08-native-full-stock-replay.json) and
[separate collision report](j08-native-full-stock-support-replay.json).
The observer hooks are no-ops in the base collision-only test, and
no runtime scene refers to either script.
