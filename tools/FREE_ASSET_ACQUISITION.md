# Free asset acquisition queue
Status: source shortlist, not downloaded assets. Codex must resolve individual items and verify licenses before acquisition. Prefer CC0. CC BY acceptable with attribution. Reject NC, ND, editorial, unclear rights and paid-only downloads. Do not scrape sites against terms or bypass login.

## Priority 1: CC0 production sources
- Poly Haven https://polyhaven.com/models ; https://polyhaven.com/textures ; https://polyhaven.com/hdris ; API documentation https://polyhaven.com/our-api . Search urban furniture, concrete, brick, asphalt, metal, wood, paving, trees, rocks, skies. Resolve API file variants and hashes; prefer 1K/2K game textures with higher source resolution only when justified.
- ambientCG https://ambientcg.com/ ; API https://docs.ambientcg.com/api/v2/ . Search Asphalt, Concrete, PavingStones, Bricks, Metal, Wood, Ground, Grass, Roofing, PaintedPlaster. Download appropriate PBR variants, retain source metadata.
- Kenney https://kenney.nl/assets : UI, icons, input prompts, audio and prototype geometry; check individual pack license and art fit.
- Quaternius https://quaternius.com/ : modular props, characters, vehicles and animation candidates; verify pack license and visual suitability.
- OpenGameArt https://opengameart.org/ : filter CC0/CC BY; individual license verification.
- Freesound https://freesound.org/ : CC0 preferred, CC BY with attribution; search skateboard rolling concrete, pop, landing, grind, footsteps, traffic, wind, rain, birds, industrial ambience. Use official API or permitted downloads; credentials only through host secrets.
- Sketchfab https://sketchfab.com/ : individually verify downloadable CC0/CC BY models, author and commercial redistribution; avoid ripped game assets, branded scans and editorial licenses.
- Google Fonts https://fonts.google.com/ : verify OFL or other suitable font license and include notices.
- Mixamo https://www.mixamo.com/ : optional animation source, account and terms review; no redistribution of raw assets outside permitted game use.
- Openverse https://openverse.org/ : discovery only; verify original source license.

## Acquisition order
P0: asphalt/concrete/paving/brick/metal/wood/glass/soil PBR; daylight/overcast/night HDRI candidates; wheel and board sounds; generic UI icons and fonts.
P1: bins, bollards, benches, lamps, barriers, pallets, crates, planters, utility cabinets, trees, shrubs, grass, rocks, generic parked vehicles.
P2: modular facades, doors, windows, roof equipment, fences, industrial props, character clothing and animations, traffic ambience.
P3: additional district-specific assets and effects after visual audit. Author precise skate rails, ramps, stairs, ledges and stunt collision against existing map dimensions; sourced visual meshes are not automatically skate-ready.

## Automation contract
Inventory existing project first. Download to staging outside runtime; store source URL, resolved download URL, author, license URL/text, SHA256, asset ID, category, dimensions, texture size and import status in manifest. Deduplicate by hash and visual review. Use official APIs where permitted, cache requests, honor rate limits. Never blindly download all catalog assets. Validate archives against path traversal, reject executable payloads, inspect glTF dependencies and texture color space. Normalize scale, pivots, normals, UVs, texel density; generate LODs and appropriate collision; preserve source files separately. Use shared materials and spatial instancing. Import pilot district and benchmark Android before bulk integration. Do not commit huge source archives blindly. Report downloaded, verified, rejected, imported and tested separately. See ASSET_LIBRARY_MASTER.md and WORLD_LOD_STREAMING_SPEC.md.

## New-asset intake gate
Run this against a reviewed manifest and isolated staging directory **before** copying any new assets into the repository:

```sh
python3 tools/asset_intake.py /path/to/reviewed-manifest.json --root /path/to/staging
```

Use Python 3.11+. The manifest is a nonempty JSON array. Each entry specifies `file`, `source` (HTTPS), `author`, `license` (SPDX), `sha256`, `dimensions_m` ([x, y, z]), `lods`, `collision`, and `notes` (collision treatment and attribution). LOD entries contain `level`, `file`, `sha256`; levels begin at 1, with the main file serving as LOD0. Collision entries contain `kind` (`collision` or `grind`), `file`, `sha256`; use `_Col` or `_Grind` filename stems. Empty lists are acceptable when no separate LOD or collision is needed; state why in notes. Invalid records or changed payloads fail closed. This verifies staged declarations and bytes; still check upstream rights, attribution, actual geometry, correct material and collision import. Legacy assets are not reclassified by this tool.
