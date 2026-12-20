# Ship Out continuous closed QA

This test opens neither the default scene nor a map route. It runs the
unchanged W3-06 / W3-07 miter and stock rider inside a temporary end-capped
longitudinal test window. Each alternative stop is staged 3 m from its
miter seam, inside its original walking surface. Both original outer
holds remain collidable. Five outward capsule sweeps span each alternate
stop and three check each original outer stop, before and after the two
original inner layers are temporarily disabled. Failure prevents stock
runs; teardown restores both original inner layers before removing any
temporary outside hold. None of these changes is persisted to a map scene.

```sh
godot --headless --path . --fixed-fps 60 --disable-render-loop \
  -s tests/shipout_continuous_closed.gd -- --pilot-kernel
# Full mounted gate (includes the 80 existing road holds):
godot --headless --path . --fixed-fps 60 --disable-render-loop \
  -s tests/shipout_continuous_closed.gd -- --full-host
```

At base `6a5ddbfa9f20ad7622708afef38ff525ddc018f5`, pinned Godot
4.8.stable.official.6b1d9928d passed the [narrow native pilot](shipout-continuous-closed-pilot.json)
with 453 checks, 20 alternate and 12 original successful outside stops,
and four stock traversals (0.85 / 1.70 m/s targets in both directions)
with no floor loss or leaving the surveyed deck. Both original inner
holds restored, both temporary alternatives removed. The pilot does not
mount the road network and does not establish full-host safety. No
distance is credited, and this is not unrestricted or mobile approval.

The [fail-closed control](shipout-continuous-closed-negative-control.json)
replaced only the temporary stops' collision layer 1 with 0 in a scratch
copy of the test. It exited 1 as intended: all ten initial alternate
hits failed, six original outside hits still passed, no inner panel was
disabled and no rider trial ran. Reproduce with a scratch copy of the
test script, replacing `stop.collision_layer=1` with
`stop.collision_layer=0`, then run the pilot command against that copy.

## Full dockyard result

The [mounted native run](shipout-continuous-closed-native.json) exited 0
with 454 checks, all 80 original road caps, 20 alternate outside stops,
12 original outside stops, and four stock traversals without floor loss
or leaving the deck. The original inner holds were restored before
temporary alternate holds were removed. This verifies the guarded
continuous fixture, not unrestricted access or device performance.

Run inputs were the pinned Godot 4.8.stable.official.6b1d9928d host,
source `6a5ddbfa9f20ad7622708afef38ff525ddc018f5`, and the exact test
blob `79a0a931c89ebe064b74843f3951d8743f5229ca` published at
`3f92236e672435c072166411f963d9110ab02ef2`. The newly published
frontage preview is separate and not loaded by this fixture.
