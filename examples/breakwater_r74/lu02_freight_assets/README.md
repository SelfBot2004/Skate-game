# Closed LU02 forklift and pallet staging

Instance [LU02FreightAssetDressing.tscn](LU02FreightAssetDressing.tscn) as a sibling of `R74Terrain` and `LU02DispatchDressing` in the existing native FreightDistrict or WholeDistrict root. A deferred setup resolves both siblings and leaves the lane empty unless the original surveyed LU02 terrain and dressing are present. No existing scene, barrier, road or route flag is changed by this package.

It adds a parked forklift in the north equipment row and two small outbound pallet stacks on the far side, distinct from the existing empty returns. Original fence, reefer rack, lashing gear, floor and locked staff gate remain. The handling props use explicit static project collision hulls. The forklift is parked geometry, not a vehicle simulation.

- `art/bd04/sketchfab/forklift.glb`: [Forklift low poly](https://sketchfab.com/3d-models/forklift-low-poly-8ab650b3982243f8b661142de50f79c9), Ricardo Sanchez, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), existing project adaptation unchanged; full notices in [sketchfab/CREDITS.md](../../../art/bd04/sketchfab/CREDITS.md).
- `art/bd04/freight/despatch/wooden-pallet.glb`: [Wooden pallet](https://tevy.dev/models/wooden-pallet), Tevy, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/); existing converted model unchanged, [source manifest](../../../art/bd04/freight/despatch/wooden-pallet.ASSET_SOURCE.json).
- Spare rack for reusable rigging: [Container Lashing Bar Rack](https://tevy.dev/models/container-lashing-bar-rack), Tevy, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/), Pack 22 compatible LOD2 (53,160 bytes), original and converted checksums in the [source manifest](../../../art/bd04/freight/spare_lashing/ASSET_SOURCE.json). Existing lashing station is not replaced.

After Godot editor import, verify using:

    godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/lu02_freight_asset_dressing_gate.gd
