# E03 East actual closed fixture: translation control

On the exact source baseline `5e237dfe36f8f8e0aa3fbb011023f076a1b0f2ff`, pinned Godot Physics 4.8.6b1d9928d at fixed 60, moving the entire mounted E03 East fixture and its surveyed centre queries by (−80, +24) m in XZ did **not** remove or move any pre-guard contact-loss tick. No meshes, inputs, tolerances or physics settings changed. No other fixture or release control was run in this comparison.

| Trial | Original losses | Translated losses |
|---|---|---|
| 2.17 m/s coast, lower chainage, offset +1.50 m | 9 (ticks 23, 38, 54, 68, 74, 87, 105, 123, 204) | Same nine ticks |
| 4.15 m/s held, lower chainage, centred | 1 (tick 47) | 2 (ticks 47, 58) |

Both held trials contacted the same real E03Section01StartHold at tick 58 and stopped. Both arms had 10/10 physical cap rays, 440/440 owned substrate rays (max sampled height drift 0.00011921 mm), zero unexpected support owners or wheel misses. Coast never hit a guard. The extra shifted loss exactly coincided with guard contact, not coasting. These selected samples do not establish position invariance in general, validate a fix or authorise opening anything.

Let the deferred guard register build at identity before shifting; a scratch attempt that shifted immediately prevented guard installation and was rejected with 0/10 cap rays. The retained test mounts and warms for three physics frames, translates the scene root and all descendants, and waits two more frames only in the shifted arm. This additional warm-up is before the rider is instanced, and is a test-harness distinction to retain when interpreting the result.

In a disposable imported checkout apply only [this combined patch](e03-native-world-shift-reproducer.patch). Run the selected East command from [the native request trace](E03_CONTACT_OVERLAY.md#exact-requested-motion-trace-on-the-unmodified-e03-fixtures) with `E03_CONTACT_QA=0 E03_DEBUG_DRAW_QA=0 E03_TRACE_ORDER=1 E03_FLOOR_AB=crown`, then repeat with `E03_WORLD_X=-80 E03_WORLD_Z=24`. Both arms deliberately exit 1 due to existing strict loss flags. SHA-256 of full stock report lines excluding newlines: original `5cb62caa02e5f2bdddad0453a405fd60f5fd2a53ae616f830415735b24d69780` (exact earlier baseline), translated (two processes reproduced the full log byte-for-byte) `fa6450a7cec1deb796080b3f03c4595be90cbd042a2003a151581a1a3d359b66`.
