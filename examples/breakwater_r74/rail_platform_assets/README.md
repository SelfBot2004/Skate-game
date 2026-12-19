# Y41 held rail-platform cargo dressing

Mount Y41RailPlatformAssets.tscn at identity as a sibling of R74Terrain in BreakwaterR74PremadePass3QA. The placement module checks the original Y41 plan bounds, actual native support and preserved no-storage strips before installing; no new floor, rail, gate, vehicle or public entrance is produced.

- Five static single-tier 20 ft transfer consignments: register **A157**, on the B25/Y41 warehouse side, in two rows interrupted by the canopy reservation.
- Seven short handling pallet buffers: **A150**, comprising 17 premade pallets. Groups are staggered between consignment ends, not scattered along the rail.
- Two dedicated twistlock stores: serving the **A162** handling role (no separate twistlock model coverage), using the supplied small Pack 22 compatible LOD2 bin. This is storage/dressing, not functioning container locks.
- Kept empty: the complete 5 m deep rail-front clear strip, the 6.75 m approach at the north end, and the PR4-02 loading canopy zone. Y42’s open HGV turning reservation is untouched pending actual swept-path verification. The existing mainland work still does not open rail or pedestrian access.

The focused independent plan test includes RL02, nearby crossings and stunts as protected footprints. It audits Game QA geometry only; no claim of actual rolling-stock clearance. The native test uses the complete Pass3 map, verifies physical solidity and terrain support, checks the earlier Y01/Y02 batch is present, and confirms original floor ownership for these placements.

## Sources

- A157: [Realistic Cargo Container 3D Model (Lowpoly)](https://sketchfab.com/3d-models/realistic-cargo-container-3d-model-lowpoly-2ef2114348b94757be2ef5222f6ce153), Vertex, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), existing project-adapted mesh unchanged; [credits](../../../art/bd04/sketchfab/CREDITS.md).
- A150: [Wooden pallet](https://tevy.dev/models/wooden-pallet), Tevy, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/), existing model unchanged; [source record](../../../art/bd04/freight/despatch/wooden-pallet.ASSET_SOURCE.json).
- A162 support asset: [Container Twistlock Bin](https://tevy.dev/models/container-twistlock-bin), Tevy, CC0 1.0; [Pack 22 compatible LOD2 source record](../../../art/bd04/freight/rail_twistlock/ASSET_SOURCE.json). Raw source and placed payload are separately pinned; importer-created loose textures are already embedded in the GLB and should not be committed.

## Reproduce

    godot --headless --editor --import --path . --quit
    godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/y41_rail_platform_assets_gate.gd
    /usr/bin/python3 tools/breakwater_qa/rail_platform_asset_clearance.py --verify
