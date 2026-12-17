# Pumpworks Spillway map assets

Open `examples/map_assets/pumpworks.tscn` and choose **Run Current Scene** (F6) in Godot 4.8. The standalone overview builds the original Pumpworks Spillway mesh and collision, service bank, catch deck, and marked apron crossover. It also includes the Pump House roof plant and intake, pipe bridge, original gauges, and route signs. The asset scene has an overview camera, not a rider or app functionality.

To instance just the map in another scene, add a Node3D using `scripts/pumpworks_spillway.gd`, wait for it to join the scene tree, and call `build()` (or `install_apron_preview()` afterwards for the crossover and arrows). The map's own spawn markers are obtained through `spawn_point(0)` and `spawn_point(1)`. It contains playable geometry and collision, but is not registered in the public game's map menu.

## Provenance

- `scripts/pumpworks_spillway.gd`, `scripts/pumpworks_roof_plant.gd`, and `scripts/industrial_gauge_kit.gd` are unchanged SkateLab procedural geometry and collision scripts. They do not load external models.
- The shared ground and concrete albedos and their Godot import options are unchanged SkateLab assets generated from a recorded seed without external imagery; see [material receipt](../../docs/MATERIAL_RECEIPT.md).
- This standalone scene adds an original Godot procedural sky, camera, and directional light only. No private profiles, photos, telemetry, app updater, or external media are required.

## Smoke test

```sh
godot --headless --editor --import --quit
godot --headless res://examples/map_assets/pumpworks.tscn --quit-after 9
godot --headless --fixed-fps 60 --script tests/public_pumpworks_assets_gate.gd
```

The gate opens the actual scene, checks loaded geometry, labels and materials, and casts real Godot floor rays on both starts, the spillway lip, catch plateau, crossover and apron. It also checks repeat initialization does not duplicate geometry. It does not certify a rider completing a route or Android performance.
