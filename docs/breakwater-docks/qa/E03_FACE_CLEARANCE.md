# E03 local face and capsule-clearance witness

On fixed-60 Godot 4.8.stable.official.6b1d9928d and exact base `09880e351a9c1ee36ee811ea46d77e53a839bdfc`, both native ride and substrate reports match the previous hashes. All 12 stock release controls match the previous result hash. Both physical closures still stop at tick 58 as in the reference reports. This is diagnostic only: no scene, rider, route approval or production change.

A downward centre-column ray at the starting, midpoint and requested endpoint poses identifies the actual paving owner and intersected triangle index. This is a local surface proxy, not evidence that the capsule slid on that triangle. Signed normal advances dot the full requested displacement with each sampled ray normal. Predicted endpoint is the starting transform plus the requested move, before the movement solver. True capsule queries use the same body RID and existing margin, without moving the body. Positive clearance change means the capsule's downward witness has farther to travel at the requested pose. Post-solver downward distance is retained separately.

| Fixture | Lost/nearby positive-Y healthy | Centre ray changed face, loss/healthy | End normal advance (µm), loss | End normal advance (µm), healthy |
|---|---:|---:|---:|---:|
| Central held | 4 / 7 | 3 / 0 | ~0 to +25.652 | ~0 |
| East coast +1.50 m | 9 / 43 | 9 / 7 | +3.921 to +19.229 | −7.436 to +5.230 |
| East centre held | 1 / 5 | 1 / 1 | +12.853 | −0.526 to ~0 |

Cohorts use healthy frames grounded before and after within ±3 ticks, deduplicated by trial/tick. Eight further non-upward Central neighbours show three face changes and endpoint normal advance −0.237 to +9.545 µm; they are not pooled in the uphill baseline.

Face changes associate with 13/14 flags vs 8/55 uphill neighbours, but one loss occurs without a switch. East coast centre-ray clearance change overlaps healthy values (+3.233 to +15.096 µm vs −3.951 to +4.535 µm). The true capsule's down clearance overlaps strongly, and at East held's sole loss it **decreases** 70.313 µm rather than increasing. The endpoint still produces a zero-motion recovery report on every flagged and matched healthy frame (14/14 and 63/63). That rules out a simple missing-endpoint-support explanation for these selected flags. Small signed advances are measured witnesses on single precision queries, not a basis for a numeric correction. There is no supported corrective classifier or universal explanation; any next controlled comparison should replay exact pose/request across original and locally planar matched substrate, retaining the same start-overlap reference, before considering a change.

## Reproduction

Use a clean disposable checkout, import with the pinned editor, and apply only [the combined patch](e03-native-face-probe.patch) (not the earlier request patch). Run the [exact Central and East native commands](E03_CONTACT_OVERLAY.md#exact-requested-motion-trace-on-the-unmodified-e03-fixtures) with `E03_CONTACT_QA=0 E03_DEBUG_DRAW_QA=0 E03_FLOOR_AB=crown E03_TRACE_ORDER=1 E03_TRACE_FACE=1` (both native reports deliberately exit 1 on the unchanged known failures). Run the standalone stock release controls at fixed 60 with `E03_BLEND_RELEASE=1`. Save logs as `central.log`, `east.log`, `release.log`, then run `python3 docs/breakwater-docks/qa/reduce_e03_native_face_probe.py LOG_DIR docs/breakwater-docks/qa OUTPUT.json`. This validates all expected hashes and paving owners, and [stores the sampled records](e03-native-face-probe.json).
