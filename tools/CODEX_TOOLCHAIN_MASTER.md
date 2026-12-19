# Codex master production toolchain

Single entry point for SkateLab. Read existing project instructions and inspect actual repository/host before changes. This supersedes conflicting candidate priorities, not existing approved map or physics. Zero mandatory software cost; verify exact release licenses, compatibility, hashes and commercial redistribution rights. No arbitrary plugin count limit. Do not install overlapping systems or upgrade engines without regression evidence.

## A — First installation candidates
| Tool | Source | Purpose |
|---|---|---|
| ND | https://extensions.blender.org/add-ons/nd/ | Hard surface |
| LoopTools | https://extensions.blender.org/add-ons/looptools/ | Mesh precision |
| Bool Tool | https://extensions.blender.org/add-ons/bool-tool/ | Architecture |
| Ucupaint | https://extensions.blender.org/add-ons/ucupaint/ | PBR painting/baking |
| UniV | https://extensions.blender.org/add-ons/univ/ | UV workflow |
| Texel Density Checker | https://extensions.blender.org/add-ons/texel-density-checker/ | Texture consistency |
| Node Wrangler | https://extensions.blender.org/add-ons/node-wrangler/ | Materials |
| F2 | https://extensions.blender.org/add-ons/f2/ | Topology |
| CAD Sketcher | https://github.com/hlorus/CAD_Sketcher/releases | Precision |
| Building Tools | https://github.com/ranjian0/building_tools/releases | Buildings |
| Debug Draw 3D | https://github.com/DmitriySalnikov/godot_debug_draw_3d/releases | Debug-only physics visualization |
| GUT | https://github.com/bitwes/Gut/releases | Tests, only if existing framework insufficient |
| glTF Validator | https://github.com/KhronosGroup/glTF-Validator/releases | Asset validation |

## B — Pilot before adoption
Terrain3D https://github.com/TokisanGames/Terrain3D/releases ; ProtonScatter https://github.com/HungryProton/scatter (follow upstream migration); Road Generator https://github.com/TheDuckCow/godot-road-generator/releases ; Cyclops https://github.com/blackears/cyclopsLevelBuilder/releases ; LimboAI https://github.com/limbonaut/limboai/releases ; State Charts https://github.com/derkork/godot-statecharts/releases ; Jolt https://github.com/godot-jolt/godot-jolt/releases (prefer native if already available, no backend switch without tests); Sverchok https://github.com/nortikin/sverchok/releases ; BlenderGIS https://github.com/domlysz/BlenderGIS/releases ; NodeToPython https://github.com/BrendanParmer/NodeToPython/releases . Terrain/roads/scatter must not overwrite approved geometry; bake placements where practical.

## C — Authoring and future candidates
Official Blender registry https://extensions.blender.org/ : BagaPie, Archimesh, ANT Landscape, TinyCAD, Mesh Align Plus, Extra Mesh/Curve Objects, MeasureIt, Precision Drawing Tools, Sapling, IvyGen, Material Utilities, UV Squares, Magic UV, Auto Bake, Node Arrange, Copy Global Transform, Cell Fracture. Resolve exact names and free editions; skip unavailable/incompatible packages.
Rigify https://extensions.blender.org/add-ons/rigify/ ; MPFB https://github.com/makehumancommunity/mpfb2/releases ; FreeMoCap https://freemocap.org/ ; fSpy https://fspy.io/ .
Godot registry https://godotengine.org/asset-library/asset : Sky3D, Waterways, runtime transform gizmos, input remapping UI, camera timeline, accessibility and debug console candidates. These are research categories, not verified packages. Native alternatives preferred when simpler. GdUnit4 https://github.com/MikeSchulze/gdUnit4/releases alternative to GUT; HTerrain https://github.com/Zylann/godot_heightmap_plugin/releases alternative terrain; FuncGodot https://github.com/func-godot/func_godot_plugin/releases alternative level workflow. Future Dialogue Manager/Dialogic, GodotSteam, XR only if scope warrants. Phantom Camera on hold per prior review.

## D — External free production tools
Material Maker https://www.materialmaker.org/ ; Krita https://krita.org/en/download/ ; GIMP https://www.gimp.org/downloads/ ; Inkscape https://inkscape.org/release/ ; Audacity https://www.audacityteam.org/download/ ; MeshLab https://www.meshlab.net/ ; Instant Meshes https://github.com/wjakob/instant-meshes ; Meshroom https://github.com/alicevision/Meshroom/releases ; COLMAP https://github.com/colmap/colmap/releases ; CloudCompare https://www.cloudcompare.org/ ; meshoptimizer https://github.com/zeux/meshoptimizer/releases ; KTX https://github.com/KhronosGroup/KTX-Software/releases ; RenderDoc https://renderdoc.org/ ; Perfetto https://perfetto.dev/ ; Android GPU Inspector https://developer.android.com/agi ; Android Studio https://developer.android.com/studio . Use as needed, no compulsory installation of every external application. CC0 assets https://polyhaven.com/ and https://ambientcg.com/ ; verify other asset licenses separately.

## E — Native first and custom systems
Blender Geometry Nodes, bpy, linked assets, baking, glTF. Godot InputMap, AnimationTree, skeletal modifiers, rigid bodies, navigation, paths, particles, spatial audio, MultiMesh, imported LOD, visibility ranges, occlusion, threaded ResourceLoader and FileAccess. Check renderer/version support.
Bespoke: skate physics, tricks, grinds, manuals, foot-board alignment, session markers, runtime placement/undo/save, traffic rules, replay capture, scoring, adaptive streaming and collision residency. Shared services: input, camera, surface metadata, audio, pooling, asset IDs, events, saves, telemetry. Do not replace these with generic demos.

## Execution contract
1. Inventory versions, renderer, target ABI, existing addons, tests and source map. Backup and use isolated test branch/profile.
2. Resolve compatible official artifacts; verify free license, maintenance, notices, hashes, binary architecture. Record resolved URL/version/SHA256/license in machine-readable lock manifest. No blind latest downloads, no paid tier, no untrusted install scripts. Use Blender registry CLI supported by installed version or UI; Godot release ZIP with actual required binaries.
3. Install A individually and smoke test. B isolated pilot, C/D only when needed. Record installed/enabled/skipped/failed and reason; continue independent work if one fails.
4. Preserve existing physics and map; run existing tests, glTF checks, headless import and Android export. No debug dependencies in release where feasible. Compare screenshots, collision, frame-time percentiles, memory and sustained thermals on actual device. No performance claims without evidence.
5. Deliver actual installation report and lock manifest, not another plan. If host unavailable report blocker accurately. Never commit secrets or huge binaries blindly.

## Supporting specifications
PLUGIN_DOWNLOADS.md; PRODUCTION_PLUGIN_REVIEW.md; blender/TOOLCHAIN.md; blender/FREE_TOOLCHAIN_QA.md; WORLD_LOD_STREAMING_SPEC.md; SANDBOX_MASTER_PLAN.md; SANDBOX_IMPLEMENTATION_MATRIX.md.
Status: consolidated selection and instructions; links are curated entry points, not all live verified; no installation or runtime validation performed by this commit.
