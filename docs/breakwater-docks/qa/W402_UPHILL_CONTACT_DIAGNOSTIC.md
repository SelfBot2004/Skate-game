# W402 stock uphill contact: exact native compact differential

Basis `ceb1710`; no inherited world was mounted. The compact two-owner fixture uses the byte-pinned relocated native macro capture and exact candidate W402 mouth. The rider runs with the same stock input/timing as the full held treatment. Each profile/direction/speed was paired between actual untouched rider and a test-only subclass observing immediately before/after the existing `move_and_slide`. Every scored tick's position, velocity, heading, grounded/wall flags and landing count matched exactly within each pair. Original rider SHA-256 and 60 Hz were independently checked. The motion/contact code and thresholds were not changed.

| Shape (identical XZ triangles) | Uphill 1.1 | Uphill 2.2 | Uphill 3.3 | Downhill runs |
|---|---:|---:|---:|---:|
| Actual accepted W402 native support | 7 | 9 | 6 | 0 / 0 / 0 |
| Same XZ, all Y flattened | 0 | 0 | 0 | 0 / 0 / 0 |
| Same XZ, affine 3% incline | 5 | 0 | 0 | 0 / 0 / 0 |
| Same XZ, affine 5.1% incline | 0 | 1 | 0 | 0 / 0 / 0 |

The native compact tests reproduce the full actual count and sampled cluster, not merely a similar failure. Every one of the 22 native flags goes from grounded immediately before the move to ungrounded immediately after. Each had **positive incoming world Y** (+0.028621..+0.105638 m/s), no pop, no wall and zero slide collisions at that move. Snap setting remained the original 0.35 m. The ray still identifies the actual mouth underfoot, away from the earlier literal macro seam. The six affine failures have the same move-stage pattern. Curvature is not required to reproduce some flags, but static grade magnitude alone does not determine frequency; neither the root cause in the physics engine nor a safe change to contact behavior is established. The unaffected downhill, flat, and independent real crest/ollie release controls remain evidence, not justification to bypass the strict gate.

## Test-driver steering polarity control

A read-only direct inherited `_walk_mesh` capture of the unchanged full old deck produced 208 usable hard faces of both halves and matched all 62 archived cut quads exactly; the captured source is byte-identical to the compact shape reconstruction (SHA 523b97019f1d1cbd782eeb726036dda8e883cab75445c7b5038959a1c7184250). The negative old-roll sign reproduces earlier map results exactly at tick 196, four off-swath frames per direction and lateral error 0.533–0.535 m with zero ground losses/walls. The test-only positive sign fixes its feedback direction (`UP × heading = -lateral_axis`) and both stock controls finish at ticks 233/234, 0 ground losses/walls/off-swath, peak ~2.183 m/s and max drift 23.184 mm. The standalone compact control flips the **old-roll test driver only**. To replay that correction in the inherited full test, use `r.steer=clampf((error if section=="old_roll" else -error)*.65,-.12,.12)` in a disposable copy. The W402 treatment remains unchanged for direct comparison, and historical full-run reports are not rewritten.

## Replay

Generate the existing exact W402 fixture JSON as in W402_WIDE_PATCH_COMPACT.md. In a warmed, disposable checkout use the generated observer path only for QA:

```sh
python3 tools/breakwater_qa/w402_observed_rider_builder.py tests/diagnostics/w402_observed_rider_generated.gd
W402_WIDE_FIXTURE=/tmp/w402-wide-fixture.json \
 W402_INCOMING_OBSERVER=res://tests/diagnostics/w402_observed_rider_generated.gd \
 W402_INCOMING_REPORT=/tmp/w402-uphill-contact.json \
 godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/diagnostics/w402_uphill_incoming_probe.gd
# Same command with extra W402_CREST_PLANE_CONTROL=1 and a separate report file for 3% and 5.1%.
godot --headless --path . --disable-render-loop --fixed-fps 60 \
 -s tests/diagnostics/w402_old_deck_source_control.gd | sed -n '/^W402_SIDE_OLD_SOURCE /s///p' >/tmp/w402-old-floor.json
W402_OLD_ROLL_DECK=/tmp/w402-old-floor.json \
 godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/diagnostics/w402_old_roll_steering_controls.gd
```

Compact contact diagnostic exit 0 means observer-versus-stock parity and source pin were verified; it does not waive separately reported strict stock losses. Both new and old physical holds remain in the existing game, and no mileage, opening, new controller physics or Android claim is made.
