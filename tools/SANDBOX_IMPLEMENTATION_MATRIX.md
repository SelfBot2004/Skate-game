# Sandbox implementation matrix

Use existing PLUGIN_DOWNLOADS.md and PRODUCTION_PLUGIN_REVIEW.md. Candidates are not installed or independently reverified here. No mandatory paid dependencies. Prefer native systems where sufficient.

## Reusable foundations
Terrain3D or existing terrain (pilot only), ProtonScatter for baked placement, Road Generator or Blender Geometry Nodes for roads, LimboAI plus NavigationServer3D for NPCs, Sky3D candidate for sky, Rigify and FreeMoCap for animation authoring, GUT or existing tests, Debug Draw 3D for diagnostics. Do not duplicate systems or replace approved map/physics. Check renderer, Android ABI, license and version before use.

## Native Godot building blocks
InputMap, touch input, AnimationTree, SkeletonModifier3D where supported, PhysicalBoneSimulator3D, RigidBody3D, SpringArm3D, Camera3D, NavigationAgent3D, Path3D, Curve3D, GPUParticles3D, AudioStreamPlayer3D, WorldEnvironment, ResourceLoader threaded loading, MultiMesh, mesh LOD and visibility ranges, FileAccess and versioned save data. Renderer-dependent features require fallback. Native editor gizmos do not automatically provide runtime placement tools.

## Custom systems
Skate physics, contact/trick/grind/manual detection, foot-board alignment, traffic rules and vehicle interactions, session marker and reset, runtime object placement with undo/redo and validation, replay transform/event capture and playback, challenge scoring, persistent object IDs, streaming residency and adaptive budgets. Build shared foundations first; use modular data-driven components, not one-off scripts per feature. Never assume deterministic physics replay across devices.

## Additional candidates to investigate before adoption
Runtime transform gizmos, input remapping UI, local save framework, camera timeline tools, procedural audio, traffic agents and accessibility UI. Do not install unverified packages merely to fill categories; assess maintenance, license, mobile compatibility and actual integration effort. Existing native APIs may be easier.

## Delivery order
1. Existing physics milestone and Android baseline. 2. Shared input/camera/audio/surface/save/test services. 3. One district streaming pilot. 4. Session markers and movable props. 5. Placement editor and saved layouts. 6. NPC/traffic and weather. 7. Replay and custom challenges. 8. Expand after performance and quality gates. See SANDBOX_MASTER_PLAN.md and WORLD_LOD_STREAMING_SPEC.md. No implementation or installation claimed.
