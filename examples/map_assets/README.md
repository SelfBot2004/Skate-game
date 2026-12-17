# Map asset scenes

Open these scenes directly in Godot 4.8. They are reusable map geometry with local art and collision. They do not install the maps into the public ramp prototype’s menu.

- [Breakwater Docks, BD-04 Rev D](breakwater.tscn): the larger dockyard, with waterfront, terrain, mega-ramp, warehouse, road and footway network, working quay and cargo dressing. [Adapted Sketchfab props and credits](../../art/bd04/sketchfab/CREDITS.md).
- [Weir Park](weir.tscn): original dish, bypass, quarterpipe, technical rail, feeder and floodwall dressing.
- [Pumpworks](pumpworks.tscn): original spillway, crossover, plant and landing deck.
- Additional original map generators: [Practice Plaza](../../scripts/practice_plaza.gd), [Metro and Summit sandbox parks](../../scripts/sandbox_park.gd), and [Street District](../../scripts/street_district.gd). Instantiate each script and call its `build()` method; for the sandbox parks, pass `metro_park` or `summit_park`.
- Public Breakwater textures use 1024px map and surface exports to keep the kit lean. Source links for the high-resolution [Poly Haven](../../art/bd04/phase22/SOURCES.md) and [ambientCG](../../art/bd04/asphalt033/SOURCE.md) originals are recorded there. Collision uses the original field and geometry, not the smaller colour atlas.
- The branded parked-car mesh is not bundled; the map uses an original unbranded parked car. No private app settings, account material, or export keys are included.

Import once with `godot --headless --editor --import --quit`, then test Breakwater with `godot --headless --fixed-fps 60 --script tests/public_breakwater_asset_gate.gd`.

For the other four previews, open `examples/map_assets/course_preview.tscn`; optional arguments are `-- --map=practice`, `-- --map=metro_park`, `-- --map=summit_park`, or `-- --map=street_district`.
