# Zero-cost toolchain audit

This supplements TOOLCHAIN.md and overrides any conflicting candidate recommendation. No paid dependency, trial, subscription, paid export or mandatory cloud service. Prefer open source and offline execution. Free-tier tools are optional only, never required. Verify each exact release's license, download availability and Blender compatibility before activation. Asset licenses are separate; prefer CC0, allow CC BY with attribution, reject NC, ND, editorial-only and unclear licenses. No automatic downloads from unverified mirrors.

## Pass 1: authoring gaps
- Native Blender Geometry Nodes, Asset Browser, linked libraries, collection instances, curve modifiers, snapping, mesh cleanup, UV packing and baking: no extra dependencies.
- Mesh Align Plus, TinyCAD, Extra Mesh Objects, Extra Curve Objects, Sapling Tree Gen, IvyGen, Copy Global Transform, Rigify: optional candidates subject to version/license checks.
- BlenderGIS only for reference/terrain when data terms allow game redistribution; never replace approved road layout.
- BagaPie, ND, Auto Bake, UniV and other named extensions remain candidates, not verified installations; use native alternatives if any required functionality costs money.
- External optional open-source tools: Material Maker, Krita, GIMP, Inkscape, Instant Meshes, MeshLab, CloudCompare, COLMAP, Meshroom. Use only when task warrants them.
- Asset sources: Poly Haven and ambientCG CC0 assets via direct downloads; no paid browser needed. BlenderKit optional free assets only after license review.

## Pass 2: optimisation gaps
- Khronos glTF Validator for exported assets; meshoptimizer/gltfpack for optional tested mesh compression and simplification; verify Godot import support before adopting compressed formats. Never compress or simplify protected collision geometry blindly.
- KTX-Software/Basis Universal and Godot native VRAM compression: test texture quality and device support; avoid double compression. Use mipmaps, normal-map-aware processing, appropriate color spaces and texture size budgets.
- Godot profiler, monitors, Android Studio/ADB, Perfetto and Android GPU Inspector (supported devices) for free CPU/GPU/memory/thermal profiling. RenderDoc optional on supported renderer/device.
- Python libraries Shapely, NetworkX, NumPy, trimesh for offline route and geometry QA; isolate dependencies from Blender's bundled Python where practical.
- Native Godot occlusion culling, visibility ranges/HLOD, MultiMesh, spatial chunks, collision layers and simplified static collision; benchmark rather than enable indiscriminately.

## Pass 3: regression and quality gates
- Record baseline screenshots, geometry counts, material counts, draw calls, memory, load times, frame-time percentiles and sustained thermal performance on target hardware.
- Check transforms, units, normals, degenerate faces, unintended intersections, missing textures, UVs, texel density, duplicate assets, broken references and export validity.
- Validate pedestrian and skate connectivity, road markings, traffic lights, parking, terrain transitions, stunt approach/landing clearance and grind edges. Protect existing stunt geometry and source files.
- Add deterministic headless Blender builds and Godot smoke tests; use existing CI or local runners without paid services. Compare outputs before accepting changes. Roll back regressions.
- Maintain version/license/hash manifest and asset provenance. Keep optional extensions disabled until needed; no mandatory AI/cloud integration.

Status: three design-review passes completed; exact package availability/license and runtime compatibility still require verification on Blender host. No installation, performance improvement or map QA execution claimed.
