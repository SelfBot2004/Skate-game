# B10 closed weighbridge office: exterior records and inspection kit

Load `BreakwaterR74WeighsideAssetsQA.tscn` to see the existing detailed
B10/Y08 fixture with this optional streetscape. Eight static premade props
occupy three pockets, all outside the yard, deck and pedestrian routes:

- **B10 west inspection stowage:** one parked industrial cart and two
  separate raised-lip totes, set back from the K3-16 skate approach.
- **B10 east records transfer:** two cartons and one transit tote inside
  the side recess, clear of the B10 door landing, ACC-B10, PC37 and Y08.
- **B10 rear consumables pocket:** one carton and one tote in the side
  strip, with clearance to the B10 structure and H03 protected envelope.

The supplied 08 workshop pack carries the original 4K asset sources.
Portable game derivatives retain the original UVs and 512px diffuse.
Their three GLB files total 339,824 bytes. See source manifests in
[the shared premade pool](../../../art/bd04/premade_shared).
Credit: Poly Haven **Industrial Storage Cart** by Jule Bielitz,
**Plastic Crate 01** by PierreB3D and **Cardboard Box 01** by Rahul
Chaudhary, all CC0 1.0. No assets are duplicated when reused by other
optional previews.

The kit is fail-closed on unsupported parent surface or out-of-pocket
asset dimensions. New collisions are limited to bounded static packaging
and cart bodies. No stock traffic, parking, signals, Y08 operation, B10
access, default map or APK changes.

Native plus footprint verification:

```sh
godot --headless --editor --import --path . --quit
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/b10_weighside_assets_qa.gd >/tmp/weighside-native.log
/usr/bin/python3 tools/breakwater_qa/weighside_footprint.py /tmp/weighside-native.log --verify
```

See [Godot and independent reserve evidence](../../../docs/breakwater-docks/qa/weighside-assets.json).
