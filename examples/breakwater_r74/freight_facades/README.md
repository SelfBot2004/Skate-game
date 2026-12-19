# B05/B06 freight facade dress

Add FreightFacadeDressing.tscn at identity as a sibling of R71Architecture and R74Terrain in BreakwaterR74PremadePass2QA. The opt-in module resolves the two actual warehouse shells, including exact survey bounds and existing east staff door. No base scene or road is modified, and no useable doorway, access route or collision roof is created.

| Register | Mounted fittings |
| --- | --- |
| A105, roller shutter | 12 closed loading-bay overlays (six per south facade facing Y01/Y02) |
| A096, gutters | Four continuous eave runs made with 154 reusable source segments |
| A097, gutter brackets | 76 repeated mounts following the actual eaves |
| A098, downpipe | Eight dedicated plinth-to-eave drops, clear of shutter bays |

Original wall collision remains and the staff doors stay locked. The 20 projecting ground-reachable items (shutters/downpipes) add their own small authored collision envelopes. Eave pieces are cosmetic above head height against a non-skate roof. Drops are above the plinth; below-ground drainage is not implied.

## License and source processing

Both are user-supplied Pack 05 assets under [Poly Haven CC0](https://polyhaven.com/license). The original file and derived checksums are in the accompanying source notices.

- [Rollershutter Door](https://polyhaven.com/a/rollershutter_door), listed by the pack as MP. Selected the clean closed style; the graffiti-display mesh is not placed.
- [Modular Metal Gutter](https://polyhaven.com/a/modular_metal_gutter), Maxim Domnin. Selected straight eave, gutter bracket and pipe modules, not the set's demonstration arrangement.

Model topology and UVs are retained. Saved 512px embedded textures and removed source display translations; Godot can regenerate any loose extracted textures from the embedded canonical files. No basis for uploading generated JPG, UID, or import cache files.

## Verify

    godot --headless --editor --import --path . --quit
    FREIGHT_FACADE_EXPORT=/tmp/facades-footprints.json godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/freight_facades_gate.gd
    /usr/bin/python3 tools/breakwater_qa/freight_facades_footprints.py /tmp/facades-footprints.json --verify
