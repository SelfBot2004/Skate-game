# Weir Park map asset kit

Open `examples/map_assets/weir.tscn` in Godot 4.8, then run that scene
(F6) to see the generated park. The actual park geometry is under
`WeirPark`; instance that node or reuse the generator scripts. The example
adds a fixed camera, sun and environment for inspection only. The existing
public ramp game's map selector and rider are unchanged.

The kit preserves the private prototype's continuous dish, circuit and bypass
terrain, closed perimeter, solid spectator terraces, maintenance sill, west
rail and optional quarterpipe/coping/feeder geometry. The quarterpipe, normally
instanced only in its practice lane, is loaded in this preview so it can be
inspected alongside the rest of the kit. The flood-control house, shelter and
flood spine are original authored scenery. The example preserves the original
distinction between rideable contact surfaces (including both grind colliders,
on collision layer 5) and decorative models; it does not make every ornamental
object collidable or include any trick/board-controller or scoring logic.

## Asset provenance

- Original procedural geometry: `scripts/weir_blockout.gd`,
  `weir_quarterpipe.gd`, `weir_control_house.gd`,
  `weir_spectator_shelter.gd`, and `weir_flood_spine.gd`.
- `art/weir/control_wall.png`: original seeded facade atlas built by
  `docs/generate_weir_control_wall.py` without external assets or fonts.
- `art/materials/ramp_concrete.png`: original seeded 512 × 512 concrete
  albedo; material and mipmapped import settings preserved. No third-party
  models, materials, or textures are included.

## Verify

```sh
godot --headless --editor --import --quit
godot --headless --fixed-fps 60 --script tests/public_weir_map_assets_gate.gd
```

The gate loads the same example scene, probes real boundaries, banks, features
and grind colliders, and checks the scenery atlas and overview frame. This
does not establish that a new rider can complete the demo lines, or measure
Android performance.
