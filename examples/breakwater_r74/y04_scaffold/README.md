# Y04 scaffold inspection staging

These are two different source models, not rebranded freight assets:
[Tevy ground bay](https://tevy.dev/models/scaffolding-ground-bay) and
[Tevy loading bay](https://tevy.dev/models/scaffolding-loading-bay), both
CC0-1.0. Compatible LOD0 GLBs are unchanged from specialist Pack 22
(SHA256 f25b0b9578af20cdc33e326ca9c6d198988c8a6894ca8d0dde1e1bfc9125b34c).
The original per-model manifests document versioned upstream URLs and hashes
and also capture the included converted payload hashes. Source images remain
embedded in each GLB; generated Godot image extracts are not source files.

The bays sit side-by-side on the northern perimeter apron within the
locked workshop. They are protected staging, not an approved climbing
structure. Each GLB is represented by one deliberately solid local blocker
so visual frame gaps do not create an untested traversal. The reserved
internal through/work volumes and existing fenced/gate assets are untouched.
The loading bay visible gate is not interactive.

| Model | XZ bounds (m) |
| --- | --- |
| Ground | -121.670, 213.350 to -118.930, 216.050 |
| Loading | -118.720, 213.550 to -115.980, 215.891 |

Minimum existing work lane setback is 0.98 m, before the 6 mm blocker
padding; nearest gap between the bays is 0.21 m and not a route.
Independent native comparison: 1,347 assertions, 1,272 unchanged
existing collision contacts, only two added blockers, original service gate
kept closed. No terrain/floor edits, new gates, or surrounding lane changes.

Mount `Y04ScaffoldStaging.tscn` as direct root sibling after
`WorkshopDressing` (with `R74Terrain`). Requires the existing work scene
proof and otherwise fails closed. On a private project after import run:

    godot --headless --path . --disable-render-loop --fixed-fps 60 --script tests/breakwater_r74_y04_scaffold_gate.gd -- res://examples/breakwater_r74/BreakwaterR74BendQA.tscn

This is desktop Godot native geometry/physics evidence, not Android
performance certification or an opening of any previously held area.
