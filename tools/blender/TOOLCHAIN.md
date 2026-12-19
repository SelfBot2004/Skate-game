# Blender production toolchain

Target: existing project Blender version, Godot 4 mobile. Do not upgrade Blender mid-build. Install in a separate authoring profile; no runtime dependency on add-ons.

## Core extension candidates
Use https://extensions.blender.org/ and verify exact package, license and version before installing. Pin tested versions and record hashes. Architecture: BagaPie, Building Tools, Archimesh, A.N.T. Landscape. Precision: LoopTools, Bool Tool, F2, ND, MeasureIt, Precision Drawing Tools, CAD Sketcher. Materials: Node Wrangler, Material Utilities, Ucupaint, Auto Bake. UV: UniV, Texel Density Checker, UV Squares, Magic UV. Organisation: Collection Manager, 3D Print Toolbox (diagnostics only). Automation: NodeToPython, Sverchok (only where native Geometry Nodes is insufficient). Optional asset sourcing: BlenderKit free assets with verified redistribution rights; prefer CC0 Poly Haven and ambientCG. Future: Rigify, MPFB, FreeMoCap, Copy Global Transform, Cell Fracture, fSpy. External/legacy packages require separate compatibility testing. No paid dependencies.

## Production rules
Use bpy and native Geometry Nodes for deterministic roads, markings, kerbs, parking, traffic lights, facades, vegetation and furniture. Preserve existing map coordinates and stunt geometry. Exclusion volumes protect skate approaches, landings, grind lines and pedestrian routes. Use shared mesh/material instances, trim sheets, baked PBR, texture mipmaps and district exports. Keep source meshes editable; generate LODs and collision separately. Never automatically decimate gameplay collision or merge across streaming boundaries. Use glTF for Godot and test imported materials, scale, transforms and collision. Profile on target Android hardware before setting budgets; compare frame time, memory and visual quality against baseline. No claim of optimisation until measured.

## Rollout
1. Inventory existing Blender version and map source; backup and baseline.
2. Install compatible core extensions individually, smoke test and pin versions.
3. Pilot one district, compare screenshots, route connectivity and stunt clearance.
4. Export to Godot, test physics and mobile performance, then expand.
5. Record asset source/license/attribution and extension versions; keep future tools disabled until needed.

Status: candidate selection only; installation and runtime testing pending access to Blender host.
