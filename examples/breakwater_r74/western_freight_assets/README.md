# Y01/Y02 freight side-storage dressing

Mount WesternFreightAssetDressing.tscn at identity as a child of the root containing R74Terrain. This is an isolated art/QA lane, not a change to the shipped level. The script validates the original Y01/Y02 survey rectangles and native substrate before adding any props. All 21 solid groups are removable with the single dressing scene. No gate, traffic state, road, building or terrain mesh changes.

- **Y01 / B05 loading apron:** three 20ft outbound containers (A157), six short pallet buffers (A150), and one parked forklift (A153).
- **Y02 / B06 loading apron:** three 20ft goods-in containers (A157), six short pallet buffers (A150), one parked forklift (A153), and a steel rack for A150 storage at the far side (a support piece, not incorrectly claimed as the A155 reach stacker).
- **Y42:** parked equipment not authorized by the apron record pending HGV sweep, so no placements there.

Configuration records all centers, headings, source paths and operational labels in PLACEMENT.json. Both core loading/turning lanes and apron approach strips are kept unoccupied; this is a no-storage envelope, not approval of a real or simulated swept vehicle path. No goods have been put on skate routes, road/crossing reservations or stunt runouts.

## Source assets

- 20ft container: [Realistic Cargo Container 3D Model (Lowpoly)](https://sketchfab.com/3d-models/realistic-cargo-container-3d-model-lowpoly-2ef2114348b94757be2ef5222f6ce153), Vertex, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- Forklift: [Forklift low poly](https://sketchfab.com/3d-models/forklift-low-poly-8ab650b3982243f8b661142de50f79c9), Ricardo Sanchez, CC BY 4.0. Both reused project adaptations are unchanged; see the adjacent [Sketchfab credits](../../../art/bd04/sketchfab/CREDITS.md).
- Pallet: [Wooden pallet](https://tevy.dev/models/wooden-pallet), Tevy, CC0, existing converted model unchanged; [source manifest](../../../art/bd04/freight/despatch/wooden-pallet.ASSET_SOURCE.json).
- Rack: [Steel pallet rack](https://tevy.dev/models/steel-pallet-rack), Tevy, [CC0](https://creativecommons.org/publicdomain/zero/1.0/), supplied Pack 11 compatible LOD2, unmodified 381,532-byte GLB with verified raw and compatible payload checksums in [source manifest](../../../art/bd04/freight/western_pallet_rack/ASSET_SOURCE.json). The GLB has embedded textures; Godot generates importer files; do not publish duplicate extract outputs.

## Reproduce

    godot --headless --editor --import --path . --quit
    godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/western_freight_assets_gate.gd
    /usr/bin/python3 tools/breakwater_qa/western_freight_asset_clearance.py --verify

The independent plan audit in docs/breakwater-docks/qa/western-freight-asset-clearance.json uses registered road, junction/crossing and separate stunt reserves. One Y02 row moved 0.75 m inward during screening because its first asset envelope overlapped PROP07; the final closest gap is 0.48 m rather than masking the planned cluster.
