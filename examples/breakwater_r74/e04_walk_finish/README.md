# E04 workshop district footway and kerb finish

The Lower and Upper E04 road ribbons already have protected, formed
left footways and kerbs. The separate preview applies restrained
station-aligned concrete slab and kerbstone divisions, soft joint shading,
and nonuniform weathering only to those four surfaces.

| Existing road ribbon | Station | Left footway |
| --- | --- | --- |
| E04 Lower | 20.50–41.25 m | 1.80 m |
| E04 Upper | 76.50–92.75 m | 1.80 m |

The plan labels both cross-sections “left”; the inherited mesh names
`RightFootway` and `RightKerb` occupy the positive survey offset. The
negative-offset maintenance lip is unchanged.

UV2.x is the original exact survey station. Joint spacing is nominally
1.68 m for slabs and 0.93 m for kerbstones, with bounded variation and
derivative-based distance fading. These are shaded lines, not physical
grooves. No meshes, props, lanes, thresholds, crossings, or boundary/cap
positions are added or moved. This claims no new road or sidewalk
distance and does not change rider physics or previous entries.

```sh
godot --headless --disable-render-loop --fixed-fps 60 --script tests/e04_walk_finish_gate.gd
```

The native check compares the exact mesh and collision identities and
collision vertex digests before/after mounting the materials, verifies the
four original E04 stops from both directions, and confirms the material
allowlist. It does not verify final lighting, GPU look, Android performance,
or run a device render.
