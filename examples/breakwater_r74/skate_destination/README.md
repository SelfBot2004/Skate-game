# Grounded skate-destination assets, opt-in QA only

These attachments do not change the default map, road/turn holds, or
the geometry of the H03 bowl or T34 step-up. Attach with an identity
parent below a closed scene with the generated `R74Terrain` node;
each site probes the actual macro collider before installing props.

- **H07PracticeRail.tscn**, western retired canyon, x/z **−191, 273**:
  one pre-made CC0 Tevy flat rail (Pack 19, compatible LOD1), with a
  4 × 4 m deck, independent box footing/posts/steel and a 2.92 m
  `rail_line()` for future authoring. No rider route or default grind
  search was changed. The base is fitted at the lowest of 25 native
  sample points, embedded by 4 mm. Its top and steel are physically
  separate; decorative curved tips are not grind contacts. The plan
  preserves a 3.4 m runout past each pad edge, at least 11.15 m from
  the expanded T34 cut/reserve (x/z −176,256 to −168,271, plus 1.5 m).
  Closest other registered skate corridor to that runout is K5-12,
  at 22.40 m. The original H07/Y03 parcel is the authorized host;
  this is not a freight-yard conversion on the default map.
- **H03ViewingFurniture.tscn**, east of the bowl closure:
  one bench facing the bowl, one planter and one bin, selected directly
  from the existing original T12 Courtyard Equipment art script.
  Their existing weathered metal texture remains credited at
  [phase22/SOURCES.md](../../../art/bd04/phase22/SOURCES.md). No new
  downloaded or copied textures. Only simple blockers follow the
  original asset bodies. Items sit on the exterior strip ≈x −159.35,
  outside the fence and west of the planned N08 formation. Not an
  entrance, no trim inside the bowl or over skate lines.

The rail and old T34 controlled columns are verified via the first
scene below; the bowl configuration and through strip via the second.
Native checks: H07 passed 850 assertions (283 inherited bodies and 469
station columns unchanged); H03 passed 84 (all three blockers grounded
within 5.29 mm of source terrain). Both attachments also installed below
one nested identity parent in the actual WholeDistrictQA with one macro
collider and the east H03 perimeter intact.
These are scene-native model and collision probes, **not** mobile
performance or completed riding trials.

```sh
godot --headless --editor --path . --import --quit
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_h07_practice_rail_gate.gd
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_h03_viewing_furniture_gate.gd
```

Open `BreakwaterR74H07DressedQA.tscn` or
`BreakwaterR74H03DressedQA.tscn` directly for close framing. The
existing inspection scenes remain unchanged.
