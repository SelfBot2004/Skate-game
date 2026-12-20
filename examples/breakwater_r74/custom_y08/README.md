# Y08 inactive freight calibration stock

Mount `Y08FreightServiceStock.tscn` in the review map as an identity-transform sibling of `R74Terrain` and `Y08ClosedYardHolds`. It refuses to install unless the existing weigh hardstand and four physical holds are present. Keeps the weigh deck, continuous service walk, mast pad and fenced perimeter clear. No collision, infrastructure activation, access change, traffic, or PC37 release.

Eight placements (13 instances), in the south service strip at Godot z=162.46–162.55 m, depict calibration supplies: an inspection cart, return-tote groups and pallet reserves. All meshes use existing assets: the industrial storage cart and plastic crate have adjacent source records in `art/bd04/premade_shared`; the wooden pallet and its source record are in `art/bd04/freight/despatch`. No binaries, signing material or vendor files changed.

- Spatial audit: `/usr/bin/python3 tools/breakwater_qa/custom_y08_clearance.py`. Minimum 2.887785 m to a distinct mapped reservation, 0.367785 m to a Y08 protected operating strip, 0.708142 m between new prop groups.
- Native focused gate: `godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/custom_y08_stock_gate.gd` after import. The fixture uses production Y08 raster clipping, hardstand/deck ownership, held yard and equipment; skips unrelated districts. Godot 4.8.stable.official.6b1d9928d passed 134 checks, including refusal without holds, 13 model instances and 0.243068 mm maximum support error.
