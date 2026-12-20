# W402 wide return: actual held stock-rider test

This supplements the corrected full held collision gate from `fad4cb6ed5fafaf6b86c50a70d9453b804acb90c`. It is not a route opening or a full map/playable release. The inherited host first has to pass its existing exact source, guards, ray and clearance checks. The test checks stock rider source hash and runs fixed 60 Hz. It never flips any collision layer, retires any original hold or modifies physics settings.

Six straight input-only treatments roll across the held stem/graded mouth in both directions, at commanded 1.1, 2.2 and 3.3 m/s, with both supports observed and the board stopped short of MouthStop. It requires every rolling frame grounded, no wall/off-path flags, adequate speed and a controlled stop. The unchanged hard deck is used for two independent rolling controls and two real stock ollie/landing controls. A separate standard Godot compact diagnostic checks six stock flat/graded/crest controls, including no-input convex release in both directions. All fourteen original and temporary guard shapes/transforms/layers are snapshotted before and after the stock treatments.

This test does **not** ride through MouthStop or into the adjacent old hard pavement from the graded mouth. The independent old deck checks do not authorize that future transition.

## Reproduce

Recreate the exact fixture and relocated cage with the existing commands in W402_WIDE_FIRST_HOST_CLEARANCE_DIAGNOSIS.md, then, in a prepared isolated full host checkout:

```sh
W402_WIDE_FIXTURE=/tmp/w402-wide-fixture.json \
 W402_WIDE_CAGE_PLAN=/tmp/w402-wide-cage-plan.json \
 W402_WIDE_FULL_REPORT=/tmp/w402-wide-host-stock-preflight.json \
 W402_WIDE_STOCK_REPORT=/tmp/w402-wide-held-stock.json \
 godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/w402_wide_held_stock.gd

godot --headless --path . --disable-render-loop --fixed-fps 60 \
 -s tests/diagnostics/e03_stock_release_controls.gd
```

The first command is a bounded, expensive optional host. Do not run it as a dependency of the default scene.

## First run diagnostic

The first actual host completed its 983 pre-trial geometry checks and kept all fourteen holds exact. All rolling treatments aborted at four ticks because the diagnostic vertical ray hit the moving stock capsule instead of the floor beneath it; there were no stock-grounding losses in those truncated samples, which cannot validate the route. Both real unchanged-deck ollies had 59 air ticks and landed; their diagnostic roof owner was likewise obscured by the rider. Preserve this withheld report rather than overwriting it.

An isolated Godot control demonstrates that same behavior (stock remains grounded, unfiltered ray observes the rider, excluding only the observed rider RID sees the floor). The corrected test excludes only that one actor from the floor diagnostic while it exists; it does not change the rider's body, motion, collision layer, idle controls, guard or actual floor/wall conditions. The old query bug is not a gameplay defect nor permission to count the truncated run as success.

## Corrected full-map rider result: still held

The corrected full run emitted 1,018 checks and five failed treatment
gates, with no engine/script errors. All fourteen original and
temporary barrier states remained exactly unchanged.

| Target speed | Toward raised mouth | Away from raised mouth |
| --- | --- | --- |
| 1.1 m/s | Traversed and stopped; 7 floor flags | Strict pass |
| 2.2 m/s | Traversed and stopped; 9 floor flags | Strict pass |
| 3.3 m/s | Traversed and stopped; 6 floor flags | Strict pass |

All six completed the controlled motion. All **22 of 1,149** rolling frames flagged by the floor check retained
independent support from W402WideMouth, with no wall or off-path
frames. They occur from u−2.8305 through u−2.2502, inside the graded
mouth and short of the physical stop. The rider origin remained
301.145–301.263 mm above that support (1.145–1.263 mm at the nominal capsule bottom). This is a real controller
floor-state loss under the existing strict gate, not missing collision
and not the self-ray instrumentation artifact from the first run.

Both old-deck rolling controls stayed grounded and supported, but
drifted outside the 0.5 m lateral test band with an incorrect
steering correction sign in the harness; report them as failures
rather than widening the band. The two old-deck ollies each spent 59
ticks in air and landed on the named original pavement; the six
separate stock release controls also passed. Use repeatable targeted
trace of the uphill grade and old-deck control before new geometry or
any controller change. Keep all holds and the original rider unchanged.
