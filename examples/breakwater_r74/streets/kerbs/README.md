# Breakwater kerb and tactile pavement kit

Use `DroppedKerbModule.tscn` for a shaped crossing mouth and
`StraightKerbModule.tscn` for ordinary kerb segments. This is original
Kirk/port-style geometry and procedural cement shading, with no external
art assets or growth of the existing road closure footprint.

Place the module origin at the centre of the road-facing mouth: local **+X**
runs along kerb, **+Z** goes inland, **Y=0** is adjoining asphalt. At default
dimensions the length is 5.40 m: 1.50 m throat, 1.20 m transition each side,
0.75 m standard tangent each end. Footway depth is 1.80 m. Configure exported
dimensions and verify both ends against the actual grade of the site.

- A physical 8 mm lip is retained at the throat, with 125 mm nominal full
  upstand outside and rounded-looking 12 mm maximum facet/bevel. The model's
  outer arris is 113 mm at the asphalt-facing line on standard sections; its
  curb deck reaches the full 125 mm a further 28 mm inland.
- The approach deck rejoins the inboard walk tie at 136 mm above the local
  roadway datum. The tactile slab bed is 800 mm deep, beginning 230 mm inboard,
  subdivided by 4 mm joints. The tactile studs are 5 mm tall visual geometry
  only, not 5 mm physical obstacles. 6 mm curb joints are visual only.
- Actual native height profile uses the same assembled triangles as the
  walking/kerb mesh. Tile joint depth and tactile bumps are deliberately not
  in that collider to avoid hidden tread snags.
- Models are **visual only by default**. Keep collision off when an existing
  physically compatible pavement owns the floor, and avoid exact coplanar
  visual overlap (replace its visible surface, not just stack two decks).
  If this module is owning pavement in an opt-in patch, remove displaced
  support first and check the seams before setting `native_collision`.
- These nominal dimensions are for a held game preview, not access
  certification. Do not infer crossing permission, legal compliance, or a
  live link from this kit.

Test with:
```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/diagnostics/dropped_kerb_module_gate.gd
```
