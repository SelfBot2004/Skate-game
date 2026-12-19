# B24 Port Operations Workshop service stock

Scope: B24 in Breakwater Docks R7.1, south of the workshop wall at z=37.
A mobile welding cart stages beside a stock cart. Three staggered loose
parts crates and one spare shop pallet sit farther east as a small
restock queue, not a ride line, desk display, or unloading lane.
The authored cluster leaves the 2.5 m continuous strip beside the wall
and keeps the existing E02/E03 approaches untouched. The nearest
conservative planned asset footprint is 3.86 m from the B24 wall;
the closest planned road edge (E03) is 12.22 m away. Two neighboring
parts crates have 0.165 m between the conservative footprint polygons
by design; this is not a walking channel.

B24ServiceStock.tscn is the standalone instanced set.
B24ServiceStockQA.tscn adds it to the existing combined premade
asset preview, not to a default game scene. There are no new roads,
grade cuts, entrances, stunts, or crossing/route openings. The set
requires the original B24 plan rectangle and closed basin route, then
validates nine native macro-ground points per object as a single
transaction before it adds static furniture. Each object uses one
box collision proxy rather than catching on wheels, hose geometry,
small rack uprights, or crate holes.

## Assets and runtime conversions

- **Mobile welding cart:** Georgii Gorbunov, [Poly Haven, CC0](https://polyhaven.com/a/portable_welding_cart), from Library Pack 08 Workshop and Logistics Props 4K. The [runtime receipt](../../../art/bd04/workshop_b24/portable_welding_cart.ASSET_SOURCE.json) preserves the original file digests. Geometry and UVs are unchanged; three unique 768px-max maps are embedded in a 1,250,672-byte single-GLB variant.
- **Industrial storage cart:** Jule Bielitz, [Poly Haven, CC0](https://polyhaven.com/a/industrial_storage_cart), same Pack 08. Uses the common [cart conversion](../../../art/bd04/premade_shared/industrial-storage-cart-lod.ASSET_SOURCE.json) rather than a second local copy.
- **Plastic parts crates:** PierreB3D, [Poly Haven, CC0](https://polyhaven.com/a/plastic_crate_01), same Pack 08. Three placements share the common [crate conversion](../../../art/bd04/premade_shared/plastic-crate-01-lod.ASSET_SOURCE.json).
- **Spare pallet** uses the existing [Tevy CC0 wooden pallet](../../../art/bd04/freight/despatch/wooden-pallet.ASSET_SOURCE.json).

Run after importing the project:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/b24_service_stock_gate.gd
```

QA is a native floor/collider and cap check, not a visual, Android
performance, or real-world access certification.
