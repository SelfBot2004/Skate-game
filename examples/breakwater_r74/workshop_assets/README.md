# B23 workshop service stock (closed inspection scene)

`B23ServiceAssetsQA.tscn` instances the existing E06 Workshop Closed
preview plus a standalone `B23ServiceAssets.tscn`. It adds an inspection
scaffold, a spare repair pallet, a tool chest, and a fluid-return pallet
south of the B23 engineering shed footprint. Yard items are placed as
working stock, not as skatable route elements. The installation fails
closed if the native basin caps, or E06 caps when E06 is present, are
missing, if native support does not match, or if the southern wall's
2.5 m clear corridor is encroached.
The construction blockout, default game and E06 road geometry are unchanged.
The same asset scene can be instanced in the closed RecoveredThree district preview.

The metal tool chest comes from Library **Breakwater Docks Acquired 08 –
Workshop and Logistics Props 4K**. It is a CC0 Poly Haven asset by Yann
Kervran (rigging) and John Hutcheson (modeling and texturing).
[Asset source and conversion record](../../../art/bd04/workshop/metal_tool_chest.ASSET_SOURCE.json)
retains the verified source hashes and runtime recipe.
The neighboring Tevy scaffold and pallet are already recorded CC0 project
assets ([scaffold](../../../art/bd04/freight/scaffold/scaffolding-ground-bay.ASSET_SOURCE.json),
[pallet](../../../art/bd04/freight/despatch/wooden-pallet.ASSET_SOURCE.json)).
The drum group is already credited to George Hager in the
[adapted CC BY 4.0 model register](../../../art/bd04/sketchfab/CREDITS.md).
No additional download was made for those three assets.

Open-frame scaffold collision follows its imported geometry; stock has one
simple support envelope each, rather than a high-poly wheel or handle proxy.
This preview does not assert a new pedestrian link, load rating, riding
approval, or Android performance.

Native test from repo root after opening/importing the project with Godot:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/b23_service_assets_gate.gd
# Repeat against the combined district host.
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/b23_service_assets_gate.gd -- --district
```
