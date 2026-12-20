# Y04 Workshop service stock

A visual and collision review in the **locked** Breakwater R7.4
workshop. These are additions to the low-traffic west perimeter and
southwest prep pocket, not new access or skating obstacles at the gate.

| Placement | Position (world X/Z, m) | Model |
| --- | --- | --- |
| Maintenance welder | −132.10 / 219.20 | Existing workshop welding cart |
| Secured tool chest | −132.12 / 224.90 | Existing B23 tool chest |
| Repair stock cart | −132.12 / 230.75 | Existing shared industrial storage cart |
| Sorted parts crate | −132.00 / 236.76 | Existing shared parts crate |
| Returns crate | −131.24 / 237.02 | Existing shared parts crate |
| Spare pallet | −132.07 / 242.58 | Existing freight pallet |
| Prep pallet | −124.40 / 244.75 | Existing freight pallet |

`WorkshopsQA.tscn` is the standalone world preview. Its stock set is
`Workshops.tscn`, an optional direct child of a Y04 host that already
contains the original `WorkshopDressing` and `WorkshopApronSurface`.
The previous district asset scene is unaffected. A missing/changed
site, gate, support or clearance makes the set fail closed. All seven
footprints are calculated from the actual imported mesh bounds, padded
before testing against native existing obstacle and protected corridor
envelopes, and checked against nine native ground samples each before
adding anything. Stock gets simple envelopes rather than tiny snags on
cart wheels or pallet slats. No playability, opening, or device claims.

All five source models are already approved CC0 runtime conversions;
no binaries were copied or added. Sources, authors, licences and hashes
are in the existing [welder](../../../art/bd04/workshop_b24/portable_welding_cart.ASSET_SOURCE.json),
[chest](../../../art/bd04/workshop/metal_tool_chest.ASSET_SOURCE.json),
[cart](../../../art/bd04/premade_shared/industrial-storage-cart-lod.ASSET_SOURCE.json),
[crate](../../../art/bd04/premade_shared/plastic-crate-01-lod.ASSET_SOURCE.json)
and [pallet](../../../art/bd04/freight/despatch/wooden-pallet.ASSET_SOURCE.json)
receipts.

After project import:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_y04_service_stock_gate.gd
```
