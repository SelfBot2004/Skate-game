# WST17 rail terminal cargo-waste details

Mount `RailWaste.tscn` at identity beside the existing `R74Terrain` in the opt-in Breakwater preview. Three original sorting carts distinguish packing board, wrap/strapping, and small metal offcuts with muted lid colours. Ribbed lids, casters, lift rails and short slatted screens dress the held terminal edge. Screen mesh instances share one asset. This adds no collision objects, terrain meshes, barriers across passages, signage asserting access, collection vehicles, new shaders, binary assets or downloads.

The authoritative WST17 rectangle is X −428 to −415 and Z 80 to 86. North 2.5 m and east 4.3 m remain untouched by the new props. These held placement strips are not an approved pedestrian/HGV access route. No changes to Y41, Y42, W404, L4-11, rail, roads, closures, or default levels. No minimum new asset-register coverage is implied.

- [Placement set](placements.json)
- [Provenance](PROVENANCE.json) and original mesh source
- [OGR survey witness](../../../docs/breakwater-docks/qa/custom-rail-waste-clearance.json): minimum 5.095 m to Y42, 3.44 m to W404, 2.0927 m to L4-11, 0.595 m to the next clear strip and 0.2 m pair separation.
- Pinned Godot 4.8.stable.official.6b1d9928d, 60 Hz: isolated authoritative macro fixture passed 169 checks, including 50 unchanged collision rays and a maximum support discrepancy under 0.001 mm. No visual, rider, phone or vehicle-sweep approval implied.

## Reproduce

    /usr/bin/python3 tools/breakwater_qa/custom_rail_waste_clearance.py
    godot --headless --disable-render-loop --fixed-fps 60 -s tests/custom_rail_waste_gate.gd
