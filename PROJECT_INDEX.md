# Project knowledge index
Active production world: newer dockyard map (user confirmed). Exact saved path/state pending inspection. Five-lane lab is a test fixture.
Read AGENTS.md and its mandatory handoff and development plan first. Existing instructions retain precedence. Target Galaxy A15 5G, Godot 4 Compatibility, landscape, 30 FPS baseline / 60 stretch, offline, private, zero mandatory cost. Protect 30% session budget for QA and handoff per AGENTS.md.

After mandatory reads, load only task-relevant research. Do not reread overlapping documents unless resolving conflicts or changed content.

| Task | Primary | Supporting only as needed |
|---|---|---|
| plugins | [toolchain](tools/CODEX_TOOLCHAIN_MASTER.md); |; [downloads](tools/PLUGIN_DOWNLOADS.md); |; [review](tools/PRODUCTION_PLUGIN_REVIEW.md) | — |
| assets | [assets](tools/ASSET_LIBRARY_MASTER.md); |; [acquisition](tools/FREE_ASSET_ACQUISITION.md); |; [qa](tools/blender/FREE_TOOLCHAIN_QA.md) | — |
| map | [plan](DEVELOPMENT_PLAN.md); |; [assets](tools/ASSET_LIBRARY_MASTER.md); |; [lod](tools/WORLD_LOD_STREAMING_SPEC.md) | — |
| performance | [lod](tools/WORLD_LOD_STREAMING_SPEC.md); |; [qa](tools/blender/FREE_TOOLCHAIN_QA.md) | — |
| sandbox | [sandbox](tools/SANDBOX_MASTER_PLAN.md); |; [implementation](tools/SANDBOX_IMPLEMENTATION_MATRIX.md) | — |
| physics | [handoff](EXTREME_HANDOFF.md); |; [plan](DEVELOPMENT_PLAN.md) | — |
| blender | [blender](tools/blender/TOOLCHAIN.md); |; [toolchain](tools/CODEX_TOOLCHAIN_MASTER.md); |; [qa](tools/blender/FREE_TOOLCHAIN_QA.md) | — |

Machine-readable index: [tools/KNOWLEDGE_INDEX.json](tools/KNOWLEDGE_INDEX.json). Status: [tools/PROJECT_STATUS.md](tools/PROJECT_STATUS.md). Use blob SHA to invalidate cached summaries; never assume stale status is current. Record research evidence once, link instead of copying. Distinguish proposed, acquired, implemented, tested and device-verified. Inspect actual HEAD before execution. Do not repeat completed work unless a defect or changed requirement warrants it.
