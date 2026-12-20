# E03 contact overlay pilot

Opt-in diagnostics only. Use a disposable checkout with Debug Draw 3D 1.7.3 installed from the [pinned setup record](../../../tools/toolchain-setup-lock.json). The unmodified game does not need the addon. Export nothing from this workspace. Configure an isolated XDG data/cache directory for headless imports as necessary.

```sh
godot --headless --editor --import --path . --quit
# Re-run each command with E03_DEBUG_DRAW_QA=0 to compare the original report.
E03_CONTACT_QA=1 E03_DEBUG_DRAW_QA=1 godot --headless --disable-render-loop --fixed-fps 60 --path . --script res://tests/breakwater_r74_e02_native_ride.gd -- res://examples/breakwater_r74/BreakwaterR74E03CentralRecoveredQA.tscn e03_central_center_at e03_central_right_at E03CentralCarriageway/Collision e03_central_terminal_guard 140.25 176.5 3.5 --unbraked-hold
E03_CONTACT_QA=1 E03_DEBUG_DRAW_QA=1 godot --headless --disable-render-loop --fixed-fps 60 --path . --script res://tests/breakwater_r74_n04_native_ride.gd -- res://examples/breakwater_r74/BreakwaterR74E03J17ApproachRecoveredQA.tscn e03_j17_approach_center_at e03_j17_approach_right_at E03J17ApproachCarriageway/Collision e03_j17_approach_terminal_guard e03_j17_approach_spans 0 3.5 --spot --unbraked-hold
```

These recorded runs deliberately used the pre-existing **assisted** comparator (`E03_CONTACT_QA=1`), not the stock rider. For stock, run with `E03_CONTACT_QA=0`. Headless tests prove API calls and trace preservation, not rendered pixels.

The [reduced assisted evidence](e03-contact-overlay-assist-evidence.json) retains exact report hashes. Central 47/48 and East 28/30 strict outcomes were byte-identical with the overlay disabled and enabled; the remaining failures stayed failures. At tick 58, two events coincide with end-barrier contacts with asphalt still below. East s210.256 at tick 91 is separate: no side or barrier contact, but the diagnostic found the same floor at 3.000000026 mm of travel in a 6 mm sweep. This distinguishes the cases; it does not justify changing a contact threshold, snapping or opening either road.

The test-only overlay logs each floor flag and draws the rider position, underfoot support normal and actual lateral contact normals. Orange means a terminal contact and magenta means no terminal contact; cyan is the expected paving owner. With the overlay unset, the optional plugin is never called. The separate gameplay entry point, physics and closure geometry are unchanged.

## Targeted true-stock follow-up
The [full evidence](e03-contact-overlay-full-evidence.json) adds three selected true-stock trials (same harness, narrowed trial list, assist disabled), separate from the 78 assisted trials. The baseline and overlay reports were byte-identical for all three. Central held lower center recorded four flags; East lower coast and held trials recorded ten combined. All 14 were on the expected paving with zero simultaneous terminal or side contacts in the captured witnesses. None of these three selected trials passed the strict gate. This keeps the contact defect open and distinct from the assisted terminal cases; the 10 physical cap rays in each fixture still passed.

## Native true-stock tick-order trace
[Exact witnesses and report hashes](e03-stock-order-native.json): the same three selected true-stock trials reran at fixed 60 Hz with observation immediately before and after `move_and_slide`. The normal replay report was byte-identical to each prior uninstrumented report. All 14 flags matched the post-slide frame number and pose, so a stale observer sample does not explain them. Floor was true before the slide and false immediately after; all 14 slides returned no collision normals. Each incoming world Y velocity was positive (0.000011–0.019012 m/s), yet the independent downward capsule sweep still hit the same asphalt after 0.84375–1.171875 mm. The [pinned Godot source](https://github.com/godotengine/godot/blob/6b1d9928daae3867beddb1110a99468b4b09cf34/scene/3d/physics/character_body_3d.cpp#L495-L501) skips its built-in floor snap when the incoming velocity faces up. This is consistent with the measured events; it is not proof that changing velocity, snapping differently, or ignoring floor flags is a safe fix.

Reproduce **only in a disposable checkout**: apply [the diagnostic patch](e03-stock-order-reproducer.patch) there (it temporarily instruments the rider and narrows the two QA scripts to the same three trials). Run the two commands above with `E03_CONTACT_QA=0 E03_DEBUG_DRAW_QA=0 E03_TRACE_ORDER=1`. The three targeted strict failures are expected. Remove the extra `E03_ORDER` lines before hashing/comparing the `CLOSED_SURVEYED_NATIVE_RIDE` records; the stored hash excludes the trailing newline. This reproducer is not applied to any published rider source. Next compare matched native flat/graded controls, preserving collider type, exact owner and all closures, before evaluating a local remedy. No geometry credit, route opening, controller correction or device claim.

## Matched synthetic native support comparison
The unchanged stock rider ran 12 trials on each 36 m × 7 m synthetic concave floor at fixed 60 Hz: each direction, 2.17/4.15 m/s and three lateral offsets. The dense flat and crowned arms had the same 576-triangle plan topology. The separate flat arm had only two triangles. All 45 support-owner rays passed per arm, with zero wrong-owner or side-collision ticks during the trials.

| Support | Floor-loss ticks | Sampled ticks |
| --- | ---: | ---: |
| Flat, 2 triangles | 0 | 1,614 |
| Flat, 576 triangles | 0 | 1,614 |
| 1.2% grade and 2.2% crown, 576 triangles | 48 | 1,575 |

All 48 flags were uphill on the exact centre line; 32 were at 2.17 m/s and 16 at 4.15 m/s. Thus triangle count alone was not sufficient to produce the drop in this comparison; the grade/crown combination was. Do not infer that every slope fails or that the real dock should be flattened. This standalone test has no road, cap, device, or release credit and does not change behaviour.

From an imported test checkout, run `godot --headless --disable-render-loop --fixed-fps 60 --path . --script res://tests/diagnostics/e03_synthetic_support_ab.gd`. See the [full native output](e03-synthetic-support-ab-native.json). Continue the equivalent crowned-versus-flat check on the exact E03 paving with the original caps and zero wrong-floor owners before scoping a correction.

## Exact E03 pavement comparison
On a disposable native scene, both arms kept the actual end barriers and the same target asphalt owner. Other static collision layers were temporarily disabled in both arms to rule out false support. The crown arm's full reports were byte-identical to the original unfiltered scenes. The flat arm altered only world Y of a duplicate asphalt collision shape to its original vertical midpoint, retaining XZ vertex triples, triangle order and programmed closures.

| Selected stock trials | Original surface | Same topology, flattened test copy |
| --- | ---: | ---: |
| E03 Central, 1,188 triangles, one held trial | 4 floor flags | 0 floor flags |
| E03 East, 816 triangles, coast and held trials | 10 floor flags | 0 floor flags |

Each fixture and arm preserved 10/10 actual cap rays with zero alternate support owners in the harness. Both held trials touched the original caps at tick 58 and stopped in both arms; both coast trials reached their expected target without a guard contact. The selected flat trials meet the unchanged strict thresholds **only as a counterfactual**, not the real road. No road shape, rider code, graphics, playable scene, or acceptance threshold was changed in the branch.

The [exact reduced evidence](e03-native-grade-control.json) is paired with a [disposable-checkout reproducer](e03-native-grade-control-reproducer.patch). Apply that patch only to an isolated checkout, not to production source. Use the two native commands earlier in this page with `E03_CONTACT_QA=0 E03_DEBUG_DRAW_QA=0 E03_TRACE_ORDER=1`, adding `E03_FLOOR_AB=crown` or `E03_FLOOR_AB=flat`; preserve the logged owners, original cap rays and thresholds. Do not apply the other ordering-trace patch to the same checkout. This comparison narrows causality to 3D road surface shape or its interaction with stock motion, not triangle count alone. It does not independently isolate crossfall, longitudinal grade or grade curvature. Test those separately and preserve real jump/crest release before trying changes.

## Isolated grade/crown and genuine release controls

The same stock rider and 576-triangle XZ mesh ran a four-way comparison at fixed 60 Hz. Only the vertex heights varied. Every profile retained the original two headings, two initial speeds, three lateral offsets and 45 support rays; there were no wrong-owner or side-contact ticks.

| Height profile | Floor-loss ticks | Sampled ticks |
| --- | ---: | ---: |
| Flat | 0 | 1,614 |
| 1.2% longitudinal grade only | 0 | 1,575 |
| 2.2% lateral crown only | 0 | 1,614 |
| Both grade and crown | 48 | 1,575 |

An independent checkout reproduced all four trial reports exactly. Every flag was on the uphill centre line, with 32 at 2.17 m/s and 16 at 4.15 m/s. In this fixture neither component alone reproduced the defect; the untested question is whether the **split crown ridge** is required or whether a one-sided crossfall plus grade suffices. This does not establish that every real-road issue has the same cause. Uphill world-Y velocity is expected from projecting motion onto the floor normal; that velocity alone is not a takeoff criterion.

The independent takeoff controls were clean in both directions: the stock ollie produced 59 consecutive air ticks on flat and combined grade/crown and landed again. A real no-input release on the synthetic 22% convex crest at 10 m/s produced 48 air ticks and re-landed in both headings, with a peak gap of about 0.77 m above the settled height. These checks protect intentional takeoff and natural crest release when assessing a future correction.

```sh
E03_CONTACT_QA=0 E03_TRACE_ORDER=0 E03_SPLIT_GRADE_CROWN=1 godot --headless --disable-render-loop --fixed-fps 60 --path . --script res://tests/diagnostics/e03_synthetic_support_ab.gd
E03_CONTACT_QA=0 E03_TRACE_ORDER=0 godot --headless --disable-render-loop --fixed-fps 60 --path . --script res://tests/diagnostics/e03_stock_release_controls.gd
```

See the [split-grade native evidence](e03-grade-crown-native.json) and the [takeoff/crest native evidence](e03-stock-release-controls-native.json). The base three-profile command remains unchanged when the split flag is unset. No rider setting, thresholds, road geometry, cap, road mileage, build or Android results changed.

## Centre ridge versus uniform crossfall

At 60 Hz, two matched test surfaces kept 1.2% uphill grade and 2.2% transverse slope, but extended one side's plane across the full width instead of joining mirror slopes at the centre. Each used the original 576 triangles, XZ coordinates, stock rider, prior inputs and same pavement owner. The single-slope sections were mirror controls, not flat roads.

| Geometry | Floor-loss ticks | Sampled ticks |
| --- | ---: | ---: |
| Grade + uniform left crossfall | 0 | 1,575 |
| Grade + uniform right crossfall | 0 | 1,575 |
| Grade + sharp centre crown | 48 | 1,575 |

All 135 preflight support rays and all in-motion owner checks passed. There were no wall-contact ticks. The 48 crowned flags matched the previous run in tick and pose; both clean runs agreed exactly. The six stock takeoff and crest results remained unchanged. The centre change of slope, rather than simply travelling uphill on an oblique plane or crossing the middle row of triangles, was necessary to reproduce these failures on this test grid. This does not establish one universal cause for the real road or justify removing its crown. Before choosing a remedy, compare height-continuous ridge controls with alternate triangulation and inspect the capsule's actual contact normals across the change of slope.

```sh
E03_CONTACT_QA=0 E03_TRACE_ORDER=0 E03_SPLIT_GRADE_CROWN=ridge godot --headless --disable-render-loop --fixed-fps 60 --path . --script res://tests/diagnostics/e03_synthetic_support_ab.gd
```

[Native trial report](e03-centre-ridge-native.json). Test-only: no production controller, roads, closures, ledgers or Android build changed.

## Same-surface triangulation and capsule witnesses

All three arms kept the sharp crown, the same vertex positions and plane heights, 576 triangles, and fixed-step stock behaviour. Changing the order of complete faces while preserving winding reproduced the exact original trial report. Replacing every quad diagonal without changing either plane reduced floor-loss ticks from 48 to 45. That changes which events appear, but does not remove the problem; triangle order and diagonal replacement are not fixes.

| Crown triangulation | Floor-loss ticks | Sampled ticks |
| --- | ---: | ---: |
| Original | 48 | 1,575 |
| Alternate quad diagonals | 45 | 1,575 |
| Reversed face submission order | 48 | 1,575 |

On the uphill 2.17 m/s centreline run, the real downward capsule sweep found the same pavement in all 94 sampled loss ticks (combined across the three arms), at 0.867–1.289 mm of travel below the output pose. None of those ticks had a slide contact. The downward sweeps also hit on all 20 sampled healthy ticks (0.864–0.902 mm), so distance alone cannot classify contact. The forward probes used previous velocity projected onto the previous floor plane, **not** the rider's actual post-force input; none hit in either class. No alternate support owners, wall contacts, or failures among the 135 geometry rays. The six real-release controls remained identical.

```sh
E03_CONTACT_QA=0 E03_TRACE_ORDER=0 E03_SPLIT_GRADE_CROWN=ridge_order E03_RIDGE_WITNESS=1 godot --headless --disable-render-loop --fixed-fps 60 --path . --script res://tests/diagnostics/e03_synthetic_support_ab.gd
```

The [native summary](e03-ridge-capsule-native.json) includes reproducibility hashes, sample sweeps and counts. Observer-on and observer-off produced the same trial report. No production change. A matched sharp-versus-rounded shoulder-width section is a useful next diagnostic before any candidate fix; it must preserve the original surveyed road profile outside the centre strip and prove the sharp control still reproduces the issue on the matched denser grid.

## Synthetic centreline blend

The stock rider was tested on the original sharp reference and three surfaces on the same denser XZ grid. Extra rows were confined to ±150 mm from centre. The matched sharp arm retained its original profile. The two rounded arms blended the crossfall only inside ±50 mm and ±150 mm, respectively, lowering the very centre by 0.55 mm and 1.65 mm. Outside each strip the height and 2.2% crossfall were preserved; uphill grade remained 1.2%.

| Profile | Triangles | Floor-loss ticks | Sampled ticks |
| --- | ---: | ---: | ---: |
| Original sharp reference | 576 | 48 | 1,575 |
| Matched dense sharp | 2,880 | 62 | 1,575 |
| 100 mm total blend width | 2,880 | 0 | 1,575 |
| 300 mm total blend width | 2,880 | 0 | 1,575 |

Both runs matched exactly, with all 180 support rays passing and no side or wrong-owner ticks. The three dense surfaces each passed a commanded ollie and landing in both directions, with 59 airborne ticks in each run. The original six launch and crest controls were unchanged. Rounding is a testable candidate, not a verified fix for either actual E03 scene, and it is not applied to any production road.

```sh
E03_SPLIT_GRADE_CROWN=crown_blend godot --headless --disable-render-loop --fixed-fps 60 --path . --script res://tests/diagnostics/e03_synthetic_support_ab.gd
E03_BLEND_RELEASE=1 godot --headless --disable-render-loop --fixed-fps 60 --path . --script res://tests/diagnostics/e03_stock_release_controls.gd
```

[Native evidence](e03-crown-blend-native.json). Next try the smaller strip on disposable copies of the actual fixtures, preserving the surveyed crossfall outside it and verifying support ownership, faces, cap rays and strict rider gates before any proposed road edit.

## Actual E03 fixture check: the narrow blend is not a fix

On disposable copies of Central and East, split the original triangles using the carriageway's own station and lateral UV2 coordinates. First verified that collision vertices were exactly the vertices addressed by those coordinates. The two candidate arms share the same subdivided XZ footprint, face winding and pavement owner. The rounded arm adjusts only the centre ±50 mm; its height change eases to zero over the final 0.75 m at each end. The measured original effective central crossfall is 1%, so the largest centre depression in this test is approximately 0.25 mm, not the synthetic 0.55 mm. No probes, contact thresholds, or cap settings were relaxed.

The first subdivision reproduced a single Central ray miss near s175.616, lateral −25 mm, in both subdivided arms. It was rejected before rider testing. Welding repeated station/lateral vertices to the same positions removed that ray miss. Baseline rider reports match the earlier exact native reports byte-for-byte.

| Selected stock trials | Original | Subdivided sharp control | 100 mm blend |
| --- | ---: | ---: | ---: |
| Central held, centreline | 4 | 4 | 3 |
| East coast, 1.50 m offset | 9 | 9 | 9 |
| East held, centreline | 1 | 1 | 1 |

Counts are floor-loss ticks, not attempts. The retained candidate arms passed 440 pavement support rays and 10 physical cap rays per fixture, without wrong-owner rider samples. Both named held caps still stopped the rider at the same first contact tick (58), with East's coast run remaining free of cap contact. The blend did not pass the unchanged strict gate. It is rejected for integration; surfaces, route credits, closure state and APK are unchanged.

Reproduce on a **disposable checkout** using the [combined diagnostic patch](e03-native-tapered-blend-reproducer.patch), not both this and a prior E03 patch. Run the exact commands earlier for Central and East with `E03_CONTACT_QA=0 E03_DEBUG_DRAW_QA=0 E03_TRACE_ORDER=1` and `E03_FLOOR_AB=crown`, `subdiv_sharp`, or `subdiv_blend` in turn. The patch intentionally selects the same three failed trials and excludes unrelated colliders in all arms. The [native comparison](e03-native-tapered-blend.json) is not a full-road or game approval. A different investigation should separate the East off-centre coast case from the two held cases and instrument actual stock motion rather than iterate the centre blend.

## Exact requested-motion trace on the unmodified E03 fixtures

The stock rider's final post-force request was recorded immediately before `move_and_slide`, with its previous velocity and floor normal. The observer used the actual body RID, pre-move global transform, requested displacement (velocity × 1/60 s) and unchanged safe margin for two read-only `body_test_motion` sweeps, differing only in whether recovery could count as a collision. A zero-motion recovery probe at the starting pose and a separate 6 mm downward probe at the resulting pose were also recorded. These public API queries are witnesses, not a trace of the engine's internal control flow: disabling recovery *reporting* does not disable recovery, and a forward miss does not imply the engine made no positional adjustment.

On the exact three known failing stock trials, instrumented and silent strict ride reports and support-height records match their previous hashes. All 440 floor rays and ten real cap rays per fixture agreed; no alternate pavement owners were observed. The off-centre East coast had no end contact, and both held trials still hit their original lower terminal at tick 58 and stopped. All 14 floor-loss events were pre-guard (or no guard), immediately post-`move_and_slide` on the same physics tick, with no actual slide contact. In every case the exact forward query missed with and without recovery reporting, while the native harness's independent downward body sweep still found the intended asphalt, checked by carriageway owner on each flagged tick. The extra fixed-length downward observation also hit (0.832–1.008 mm travel); its contact name is a local collider label, not the full carriageway owner. The requested input had positive world Y, but was tangent to the previous floor within floating-point noise, with no pop request.

| Native case | Floor flags | Neighbouring grounded frames with positive requested world Y | Positive-Y neighbours with both reported recovery and actual slide contact |
| --- | ---: | ---: | ---: |
| Central centre held | 4 | 7 | 7 |
| East +1.50 m coast | 9 | 43 | 43 |
| East centre held | 1 | 5 | 5 |

Neighbour means a tick within ±3 of a flagged tick, with floor true before and after, deduplicated within a trial. In addition to the 55 positive-Y healthy neighbours, eight healthy Central neighbours had nonpositive world Y: three had reported recovery and an actual slide contact, and five stayed grounded without either. An ordinary forward hit is not required for healthy uphill contact. Zero-motion recovery reported a contact for **all** 14 flagged and **all** 63 healthy neighbouring frames, so a starting recovery witness alone doesn't distinguish the two. One fault (Central tick 25) had about 0.103 mm of upward query recovery travel even though the forward test returned false and the actual move reported no slide contact; the exact sweep's returned travel still matched actual displacement to within 0.004 mm. These findings separate a missing recovery-contact witness on the selected uphill flags from applying positive world Y alone, and do not prove whether initial clearance, local face/normal selection or engine-specific motion recovery causes that difference. A downward gap or positive world Y alone should not be used as a corrective classifier. No thresholds, floor snapping, production physics or playable scene were modified.

### Reproduction
On a fresh, imported disposable test checkout, apply only [the combined request-trace reproducer](e03-native-request-reproducer.patch), not another instrumented patch. Run the two exact native commands at the top of this page with `E03_CONTACT_QA=0 E03_DEBUG_DRAW_QA=0 E03_FLOOR_AB=crown E03_TRACE_ORDER=1`, and repeat with `E03_TRACE_ORDER=0`. These commands deliberately return status 1 for known strict failures; malformed output or any mismatch with prior hashes is not a valid result. Use `E03_BLEND_RELEASE=1` with the standalone release command earlier in this page on both observer modes; 12 controls still preserve real ollies (59 air ticks) and no-input convex releases (48 air ticks). In [the reduced evidence](e03-native-request.json), `native_harness_support` retains actual named pavement owners; run [the reducer](reduce_e03_native_request.py) against the three pairs of logs named `{central,east,release}-{0,1}.log` with arguments: log directory, `e03-native-tapered-blend.json`, then output JSON path. This is diagnostic evidence only, not an opening approval.

The [isolated built-in backend control](E03_BACKEND_CONTROL.md) found many more losses with Jolt on uniform as well as crowned synthetic grades, plus one failed release control. Keep the production backend unchanged.
