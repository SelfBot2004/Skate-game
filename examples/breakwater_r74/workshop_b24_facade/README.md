# B24 port workshop service façade

Opt-in, visual-only dressing for the existing closed ACC-B24 service wall
in Breakwater R7.4. Nothing changes the door, ground, collision, or live
lighting. This works with the early held N04 view as well as later compound
views that retain the original B24 architecture and N04 physical holds.

| Fitting | World X/Z (m) | Bottom above workshop threshold |
| --- | --- | --- |
| Workshop condenser | 4.80 / 68.00 | 3.20 m |
| West shutter floodlight | 7.50 / 68.00 | 4.20 m |
| East shutter floodlight | 20.50 / 68.00 | 4.20 m |
| East corner security fitting | 23.00 / 68.00 | 3.90 m |

Each fitting has an original powder-coated backplate and reuses an
approved shared project mesh:
[exterior condenser](../../../art/bd04/premade_shared/exterior-aircon-unit-lod.ASSET_SOURCE.json),
[wall floodlight](../../../art/bd04/premade_shared/Pack06WallFlood-CREDITS.md)
or [security fitting](../../../art/bd04/premade_shared/SECURITY_LIGHT_CREDITS.md).
The adjacent receipts record licences, provenance, authors and hashes.
No geometry or textures are copied.

Nine native rays must verify each backplate against its original left or
right jamb. Nine probes per model require a complete 3 m overhead
clearance, and exported mesh bounds keep each assembly at least 3 m
sideways from the ACC-B24 door centre. They also keep the fittings
below the eaves and out of the middle shutter/threshold region. The new
objects live south of B24, away from the earlier stock placements at
z≈32; baseline road, gate and skate geometry are unaffected. No Android
performance or operational approval.

Mount `B24FacadeService.tscn` as a direct sibling of `R71Architecture`,
`R74Terrain` and `N04BasinHolds`. Independent preview in
`B24FacadeServiceQA.tscn`, with regression after Godot import:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_b24_facade_service_gate.gd
```
