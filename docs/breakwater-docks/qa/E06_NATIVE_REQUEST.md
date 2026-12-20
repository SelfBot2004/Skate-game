# E06 workshop stock motion request and guard distinction

Pinned Godot 4.8.stable.official.6b1d9928d, fixed 60 Hz, unchanged closed E06 scene and rider behavior. The full native report is byte-identical with the probe enabled or disabled. All 48 trial names, scores, loss counts, stop and guard results, wheel misses and errors match the prior stock baseline: 24 strict passes, 230 flags and 10 passing physical terminal rays. There is no contact assist or map change.

The read-only probe samples both headings of the +1.18 m coast at 2.17 and 4.82 m/s and all twelve held trials. “Healthy” means grounded before and after a tick within ±3 ticks of a flagged frame in the same trial; same tick is counted once. Queries use the actual rider body RID, current transform and stock safe margin. The requested displacement is the final controller velocity times delta, before `move_and_slide`. Public probe results do not directly expose the solver's internal logic.

| Cohort | Ticks | Starts with static recovery | Ordinary forward hit | Recovery-reported forward hit | Actual slide contact | Actual wall state |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Selected coast losses | 22 | 22 | 0 | 0 | 0 | 0 |
| Nearby uphill coast healthy | 87 | 87 | 0 | 87 | 87 | 0 |
| Held losses | 6 | 6 | 6 | 6 | 6 | 6 |
| Nearby uphill held healthy | 18 | 18 | 0 | 18 | 18 | 0 |
| Nearby non-rising held healthy | 12 | 12 | 0 | 12 | 12 | 12 |

All rows have an independent correct paving ray and a post-motion downward capsule hit. All 22 selected coast losses have positive world-up velocity, but the requested velocity is tangent to the prior floor (absolute signed normal velocity within 1.87e−8 m/s). Actual motion also stays nearly tangent (−0.000048 to +0.000036 mm signed displacement). This matches the selected E03 coast query pattern on a separate native fixture. The six held losses occur at the guard and list the named real E06Section01StartHold slide collider; actual prior-plane separation is +0.0477 to +0.1320 mm even though the initial request is tangent. Healthy low/non-rising held neighbours may still carry a wall state even though their reported slide list contains only the asphalt collider, so wall state is not sufficient by itself to classify a guard hit. The selected cohorts do not imply general causality or a production fix.

Separately, the existing standalone 12 jump and convex-crest release suite ran with the patched rider and observer both off and on. Its unchanged result-line SHA-256 is `6e5b9f0aef1ee7b9e5d2206d647c405e49c8b86e56c4b86f021a5bf99e4b985b`. This is a regression control, not a mounted E06 release test.

## Reproduce

On a disposable imported checkout at `5e237dfe36f8f8e0aa3fbb011023f076a1b0f2ff`, apply only [the combined E06 diagnostic patch](e06-native-request-reproducer.patch). Run the E06 native command in the [construction handoff](../../../BREAKWATER_HANDOFF.md#e06-workshop-approach-separate-fixture) twice with `E03_TRACE_FACE=0 E03_CONTACT_QA=0 E03_DEBUG_DRAW_QA=0`, setting `E03_TRACE_ORDER=0` and `1` respectively, saving standard output and errors to `off.log` and `on.log`. Nonzero exit is expected from the unchanged strict flags. Run:

```sh
python3 docs/breakwater-docks/qa/reduce_e06_native_request.py LOG_DIR \
  docs/breakwater-docks/qa/e06-workshop-stock.json OUTPUT.json
```

[Reduced native evidence](e06-native-request.json) records the exact full native output hash and selected cohorts. No routes were opened or approved.
