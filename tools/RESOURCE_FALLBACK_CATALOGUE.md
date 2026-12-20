# Resource fallback catalogue
Use alongside PLUGIN_DOWNLOADS.md, BREAKWATER_TOOLCHAIN_OVERRIDE.md, WORLD_DRESSING_LIBRARY.md and FREE_ASSET_ACQUISITION.md. Candidate URLs below are not live-verified in this session. Resolve exact package/version/license on host. Never use random binary mirrors or bypass authentication/licensing.
## Blender
Primary registry https://extensions.blender.org/ ; official legacy source https://github.com/blender/blender-addons ; Blender manual https://docs.blender.org/manual/en/latest/ ; Blender releases https://download.blender.org/release/
- ND / precision modelling: registry, CAD Sketcher https://github.com/hlorus/CAD_Sketcher ; native snapping, modifiers and bpy.
- LoopTools / Bool Tool / F2 / Mesh Align Plus / MeasureIt / PDT / TinyCAD / Extra Mesh and Curve Objects: registry then compatible official legacy source where present; native mesh operators, boolean modifiers, snapping and scripted geometry.
- Ucupaint: https://github.com/ucupumar/ucupaint ; native shader nodes and texture painting; Material Maker https://www.materialmaker.org/
- UniV / Magic UV / UV Squares / texel density tools: registry; native UV editor, pack islands and scripted texel density.
- Node Wrangler / Node Arrange / NodeToPython: registry; native nodes and bpy.
- Sverchok: https://github.com/nortikin/sverchok ; native Geometry Nodes.
- Building Tools / Archimesh / BagaPie / Sapling / IvyGen: registry or upstream linked by official listing; modular meshes and Geometry Nodes.
- Rigify / MPFB / FreeMoCap: registry, https://github.com/makehumancommunity/mpfb2 , https://github.com/freemocap/freemocap ; native armatures and authored animation.
## Godot
Primary https://godotengine.org/asset-library/asset ; engine releases https://github.com/godotengine/godot/releases ; docs https://docs.godotengine.org/
- Debug Draw 3D https://github.com/DmitriySalnikov/godot_debug_draw_3d ; native ImmediateMesh and debug overlays.
- ProtonScatter https://github.com/HungryProton/scatter ; seeded offline placement and MultiMesh.
- LimboAI https://github.com/limbonaut/limboai ; State Charts https://github.com/derkork/godot-statecharts ; native state machines and NavigationAgent3D.
- GUT https://github.com/bitwes/Gut ; GdUnit4 https://github.com/MikeSchulze/gdUnit4 ; existing headless QA.
- Terrain3D https://github.com/TokisanGames/Terrain3D ; HTerrain https://github.com/Zylann/godot_heightmap_plugin ; existing surveyed terrain remains primary.
- Road Generator https://github.com/TheDuckCow/godot-road-generator ; existing coordinate-driven road builders remain primary.
- Jolt https://github.com/godot-jolt/godot-jolt ; existing physics backend remains primary; benchmark before switching.
- Camera, gizmos, replay, input remap, UI, audio, weather: asset library then native Camera3D, SpringArm3D, InputMap, Control, AudioStreamPlayer3D, WorldEnvironment and custom code. Verify Compatibility/Android.
## Offline utilities
- meshoptimizer https://github.com/zeux/meshoptimizer/releases ; Blender decimation and native imported LOD.
- glTF Validator https://github.com/KhronosGroup/glTF-Validator ; https://github.khronos.org/glTF-Validator/ ; Blender/Godot import diagnostics.
- KTX https://github.com/KhronosGroup/KTX-Software/releases ; Basis https://github.com/BinomialLLC/basis_universal ; native Godot texture import.
- Spatial QA: https://gdal.org/ , https://shapely.readthedocs.io/ , https://networkx.org/ , https://trimesh.org/ ; https://pypi.org/ ; existing spatial scripts and standard-library geometry where appropriate.
- Testing https://pytest.org/ ; unittest and existing QA.
- Profiling https://renderdoc.org/ , https://perfetto.dev/ , https://developer.android.com/agi , https://developer.android.com/studio ; Godot native profiler and adb.
- Art https://www.materialmaker.org/ , https://krita.org/ , https://www.gimp.org/ , https://inkscape.org/ , https://www.audacityteam.org/ ; Blender native tools.
- Geometry https://www.meshlab.net/ , https://github.com/wjakob/instant-meshes , https://www.cloudcompare.org/ ; Blender native mesh tools.
- Photogrammetry https://colmap.github.io/ , https://github.com/alicevision/Meshroom , https://fspy.io/ ; authored geometry.
## Assets by category (ordered candidates, not interchangeable licenses)
- Photoreal props: https://polyhaven.com/ ; https://sketchfab.com/ ; https://www.blenderkit.com/ ; https://www.fab.com/ ; original procedural models.
- Industrial/marine/street: same sources plus https://opengameart.org/ ; existing dockyard library and modular bpy models.
- PBR textures: https://ambientcg.com/ ; https://polyhaven.com/ ; https://www.cgbookcase.com/ ; https://www.sharetextures.com/ ; original Material Maker/Blender materials.
- HDRI: Poly Haven; https://ambientcg.com/ ; procedural sky.
- Decals: ambientCG, Poly Haven, https://opengameart.org/ ; original procedural decals.
- Vegetation: Poly Haven, Sketchfab, BlenderKit; Geometry Nodes and authored meshes.
- Low-cost background props/UI: https://kenney.nl/assets ; https://quaternius.com/ ; OpenGameArt; original assets.
- Characters/animation: https://www.mixamo.com/ ; Quaternius; https://www.makehumancommunity.org/ ; MPFB/Rigify and authored animation. Verify rig and redistribution terms.
- Sound effects/ambience: https://freesound.org/ ; https://sonniss.com/gameaudiogdc ; https://pixabay.com/sound-effects/ ; https://opengameart.org/ ; original recordings and procedural synthesis. Check each license, including source redistribution restrictions.
- Music: https://opengameart.org/ ; https://freemusicarchive.org/ ; original music; verify synchronization and distribution rights.
- Fonts/UI icons: https://fonts.google.com/ ; https://github.com/google/fonts ; https://lucide.dev/ ; https://kenney.nl/assets ; native UI.
- Reference imagery: https://openverse.org/ ; https://commons.wikimedia.org/ ; use only verified rights for incorporation.
## Acquisition and failover rules
For every resource store primary URL, official upstream/release URL, alternative resource IDs, pinned version, compatibility, author, license URL/text, redistribution permissions, expected SHA256, actual SHA256, cache location and status. Keep reviewed packages in permitted local cache; do not commit restricted raw assets. Prefer CC0 and permissive commercial-use assets. A free download is not automatically redistributable. Never replace skate-critical geometry with an approximate asset without QA. If a source fails, log reason, try official alternate then compatible older version, then equivalent free alternative or native implementation. No paid fallback. Verify all candidates before use. Preserve original asset IDs and placement reservations when substituting. No runtime dependency on asset websites. This catalogue does not claim downloads, link verification, installations or license approval.
