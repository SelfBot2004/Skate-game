# Plugin downloads — zero-cost production candidates

Use the installed Blender/Godot versions to select compatible releases. URLs below are official project or registry entry points, not pinned binaries. Verify license, release compatibility, checksum and Android support before installing. Do not install paid tiers or demo assets. No automatic engine upgrade.

## Blender
Official registry: https://extensions.blender.org/ — use Preferences > Get Extensions or `blender --command extension --help` to inspect supported CLI syntax, sync registry and install compatible package IDs. Prefer registry installation over manual ZIPs.

| Tool | Download / registry |
|---|---|
| ND | https://extensions.blender.org/add-ons/nd/ |
| LoopTools | https://extensions.blender.org/add-ons/looptools/ |
| Bool Tool | https://extensions.blender.org/add-ons/bool-tool/ |
| Ucupaint | https://extensions.blender.org/add-ons/ucupaint/ |
| UniV | https://extensions.blender.org/add-ons/univ/ |
| Texel Density Checker | https://extensions.blender.org/add-ons/texel-density-checker/ |
| Node Wrangler | https://extensions.blender.org/add-ons/node-wrangler/ |
| F2 | https://extensions.blender.org/add-ons/f2/ |
| Rigify | https://extensions.blender.org/add-ons/rigify/ |
| CAD Sketcher | https://github.com/hlorus/CAD_Sketcher/releases |
| Building Tools | https://github.com/ranjian0/building_tools/releases |
| Sverchok | https://github.com/nortikin/sverchok/releases |
| BlenderGIS | https://github.com/domlysz/BlenderGIS/releases |
| MPFB | https://github.com/makehumancommunity/mpfb2/releases |
| NodeToPython | https://github.com/BrendanParmer/NodeToPython/releases |

For remaining Blender candidates in PRODUCTION_PLUGIN_REVIEW.md search the official registry by exact name; do not guess package IDs. Native Geometry Nodes, bpy, Asset Browser, glTF, UV and baking need no download.

## Godot
Official asset library: https://godotengine.org/asset-library/asset — use editor AssetLib where compatible. For GDExtensions select release ZIP containing binaries for editor OS and Android target ABI; do not use GitHub source ZIP as a substitute. Install into project addons/ on a test branch, enable editor plugin if required, retain license notices.

| Tool | Official release/download entry |
|---|---|
| Debug Draw 3D | https://github.com/DmitriySalnikov/godot_debug_draw_3d/releases |
| GUT | https://github.com/bitwes/Gut/releases |
| Terrain3D | https://github.com/TokisanGames/Terrain3D/releases |
| ProtonScatter | https://github.com/HungryProton/scatter (follow upstream migration link) |
| Road Generator | https://github.com/TheDuckCow/godot-road-generator/releases |
| Jolt | https://github.com/godot-jolt/godot-jolt/releases (prefer built-in if available) |
| Godot State Charts | https://github.com/derkork/godot-statecharts/releases |
| LimboAI | https://github.com/limbonaut/limboai/releases |
| Cyclops | https://github.com/blackears/cyclopsLevelBuilder/releases |
| HTerrain | https://github.com/Zylann/godot_heightmap_plugin/releases |
| FuncGodot | https://github.com/func-godot/func_godot_plugin/releases |
| GdUnit4 | https://github.com/MikeSchulze/gdUnit4/releases |
| Git plugin | https://github.com/godotengine/godot-git-plugin/releases |
| GodotSteam | https://github.com/GodotSteam/GodotSteam |
| XR Tools | https://github.com/GodotVR/godot-xr-tools/releases |

## External tools and assets
https://polyhaven.com/ ; https://ambientcg.com/ ; https://www.materialmaker.org/ ; https://krita.org/en/download/ ; https://www.gimp.org/downloads/ ; https://inkscape.org/release/ ; https://www.audacityteam.org/download/ ; https://www.meshlab.net/ ; https://github.com/wjakob/instant-meshes ; https://github.com/zeux/meshoptimizer/releases ; https://github.com/KhronosGroup/KTX-Software/releases ; https://github.com/KhronosGroup/glTF-Validator/releases ; https://renderdoc.org/ ; https://developer.android.com/agi ; https://perfetto.dev/ ; https://developer.android.com/studio ; https://freemocap.org/ ; https://fspy.io/ ; https://github.com/alicevision/Meshroom/releases ; https://github.com/colmap/colmap/releases ; https://www.cloudcompare.org/ .

## Codex installation order
1. Inventory versions and existing addons. Backup and create isolated test branch/profile.
2. Resolve official registry package IDs or release assets; check free commercial-compatible license and version; record resolved URL and SHA256 in a lock manifest.
3. Install core Blender editor extensions and Godot debug/test tools first. Smoke test individually. Evaluate terrain/scatter/road tools in isolated pilot; no replacement of approved map or physics.
4. Run existing tests and Android export. Record actual installed versions and results; skip incompatible candidates with reasons.
5. Future tools remain optional until needed. See PRODUCTION_PLUGIN_REVIEW.md and blender/FREE_TOOLCHAIN_QA.md.

Status: curated entry URLs, not live-verified direct binaries or completed installation. Resolve exact compatible artifacts on host; remaining candidates require registry lookup.
