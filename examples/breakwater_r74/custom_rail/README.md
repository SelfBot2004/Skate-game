# Held Y41 apron handling details

Mount `Rail.tscn` at identity beside `Pass4Rail` and `R74Terrain` in the existing Breakwater R7.4 Pass4 map. This opt-in fragment adds six independent, already approved meshes in the residual equipment pockets of the B25 side of the Y41 platform. The first half has north intake and pre-canopy bar racks plus a lock return; the southern half keeps two maintenance carts withdrawn to the staff edge and a second lock return between consignments. The five containers, seven pallet buffers and two twistlock groups from Pass4 are retained.

The complete rail-front route, north approach, canopy, track and Y42 HGV turning reservation are unchanged. New props have no collision and are not approved for playable access, moving freight, operational railway or traversal. No new binaries, terrain, roads, thresholds, route geometry or gate changes. The mount fails closed if the existing native ground owner or any nine-point footprint support sample is wrong.

## Reused assets

- Two Tevy lashing racks, CC0-1.0; [existing payload provenance](../../../art/bd04/freight/spare_lashing/ASSET_SOURCE.json).
- Two Tevy twistlock bins, CC0-1.0; [existing payload provenance](../../../art/bd04/freight/rail_twistlock/ASSET_SOURCE.json).
- Two Jule Bielitz Poly Haven industrial storage carts, CC0-1.0; [existing payload provenance](../../../art/bd04/premade_shared/industrial-storage-cart-lod.ASSET_SOURCE.json).

These are supporting props, not new register-coverage approvals. Exact transforms and envelope dimensions are in [placements.json](placements.json).

## QA

    godot --headless --editor --import --path . --quit
    godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/custom_rail_asset_gate.gd
    godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/custom_rail_asset_gate.gd -- --rail-subset
    /usr/bin/python3 tools/breakwater_qa/custom_rail_asset_clearance.py

The OGR survey screen checks explicit keep-outs, legacy props, junction and crossing registers, stunt envelopes and access links. Minimum accepted gaps on this layout are 1.205 m to a protected reserve, 0.555 m to a no-storage strip, and 0.405 m to an existing prop. These are not a swept path or real-world clearance certification.

Godot 4.8.stable.official.6b1d9928d, fixed 60 Hz: the isolated native macro terrain + original Y41 platform fixture passed 109 checks, including 51 identical before/after physics rays. Maximum floor support error was 0.269 mm. This result covers the isolated fixture, not renderer output, connected rider access or Android.
