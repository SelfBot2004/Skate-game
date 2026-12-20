# B27 utilities stock

Two enclosed maintenance-stock pads north of the **B27 Marine Waste Reception**
building. The long rack stores two spare flanged spools; the lower inspection
stand displays two short blanks for the sampling skid. Each has a level
concrete top with contoured corners, simple collision, support cradles, low
tray lips, and blind caps. There are no live connections or changes to the
existing two operating-area inspection skids.

| Unit | Centre X,Z (m) | Full pad footprint | Minimum gap to closest old skid |
|---|---|---|---|
| Contained spare rack | −41.50, 117.50 | 2.50 × 1.18 m | 2.66 m |
| Flange inspection stand | −40.30, 113.60 | 1.44 × 0.96 m | 1.96 m |

Plan-screen gap to the protected 2.4 m staff strip is at least 1.72 m.
Native terrain must already be present and retain the closed-district
guards. No terrain, access, traffic, route openings or play-scene changes.

Uses four instances from the existing [Pack05 derivative receipt](../../../art/bd04/plant_b27/industrial-pipe-spools.ASSET_SOURCE.json)
of Jorge Camacho's Poly Haven modular industrial pipe kit, CC0. No new download
or duplication of mesh payloads. Support, end-disc and tray parts are original.

Open `res://examples/breakwater_r74/custom_utilities/UtilitiesQA.tscn` after
importing the project, or add `Utilities.tscn` as an identity child of the
Pass4-or-newer guarded preview. Native comparison:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_custom_utilities_gate.gd
```
