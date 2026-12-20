# W402 intact outer blend is too steep for a connected route

The original Godot source emitter was replayed without a full world
mount; all 62 cut quads match the prior actual native footprint export
after native float32 restoration. The exact emitted pavement triangles
over s9–10 have 24 facet records across the full 2.5 m clear width.
From each actual plane normal, the longitudinal grade peaks at
14.446880% (s9.308223–9.50, -1.25 to 0 m lateral band). Crossfall
peaks at 1.200001% (s9.965627–10, 0 to 1.25m lateral band).
This is the original, not a speculative new grade.

The s9 native fallback can seek exact preserved old collision and prove
a safe new rolled approach, but cannot claim compliant continuous
skating/walking while this steep old ramp remains untouched. Do not
count metres, open guards, or weaken the gate. The s9.75 variant solves
the exact s10 seam normal but still changes six old downstream
centreline native normals when shortening the old concave shape.
Any future controlled regrade must address both independent failures.

```sh
git apply docs/breakwater-docks/qa/w402-old-blend-source-witness-reproducer.patch
godot --headless --path . --disable-render-loop -s tests/w402_original_initial_blend.gd
```
