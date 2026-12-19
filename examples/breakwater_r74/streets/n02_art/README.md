# N02 cross-port distributor asphalt

Native Godot shader materials only. Fit `N02AsphaltFinish.tres` to
`R74Terrain/N02Carriageway` as a material override in the held QA scene.
Depends on the carriageway's exact surface UV2 = (survey station, lateral
offset), in metres. Reuses ambientCG Asphalt033 CC0 source textures already
in the project (see art/bd04/asphalt033/SOURCE.md). No extra external files.
`surface_4k.webp` and `normal_roughness_4k.webp` use the shared project's
effective texture resolution; filenames do not establish dimensions.

Broad tone variation and the two rotated texture projections reduce visible
tiling. Subtle tyre polishing dulls two wheel pairs, and dust is confined to
the verge edge. Two irregular closed flush repairs, not holes or geometry,
are staged in surface coordinates (92.2, +1.75) and (123.8, −1.54).
There are no physical sequelae or camera, terrain, blocker or gate changes.

`N02IndicativeDashQA.tres` is the optional same-material planning proof.
It adds only measured faded 100 mm diagram-1008 candidate dashes from the
R7.2 register. It leaves PC12 [99,103] and PC37 [124.352,128.352] unpainted;
open neither crossing. No zebra, tactile, yield/stop, pedestrian
priority, installed kerb drop, route opening, or operational traffic claimed.
Drop clipped 74–76 at the terminal cap; no half dash at fixture edge.
The basic scene material defaults to no line paint unless the planning
QA preset is explicitly assigned. Exact source match is not visual inspection
or real-world compliance certification.

After Godot import, run the native resource and material/geometry gate:

    godot --headless --path . --disable-render-loop --fixed-fps 60 --script tests/breakwater_r74_n02_finish_gate.gd -- res://examples/breakwater_r74/BreakwaterR74N02QA.tscn

Native: 2,816 checks each on the actual closed N02 scene with unpainted
and indicative dashed materials. Paired exact traces: 1,403 road samples;
all 471 prior shape records and raw visible road arrays unchanged.
Separate Mesa GLES swatch (translated shader built-ins only) compiled,
linked and sampled all nine intended dashes with no bright paint in either
held interval. It is an offline material sample, not a Godot viewport.
