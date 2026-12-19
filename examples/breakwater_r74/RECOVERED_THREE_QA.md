# CP22 three recovered closed sections
Source base: 9f3be18. Standalone inheritance remains opt-in. Each lane still runs its original grade, clipping, art and reservation code. The recovered terrain chain uses a scene-specific bit mask; only the three-road QA scene enables all modes. It intentionally does not connect them.

| Section | Hard paved span | Formation extent |
|---|---:|---:|
| N03 P03 | 299.25–309.25 m | 298.00–310.50 m |
| E01 East | 154.25–170.25 m | 153.00–171.50 m |
| E05 West | 12.25–27.75 m | 11.00–29.00 m |

The sections provide 41.5 m of hard road in total. Both ends of each are independently guarded by existing world-layer hold hardware. The optional scene does not replace the app's default map, traffic, spawn, route selection, controller, or assets. No junction, crossing or through route opens.

From the Godot project root:
    godot --headless --path . --script res://tests/cp22_recovered_three_gate.gd

The combined gate checks one macro body, exact multiplicity and positions of macro triangles as the sum of three standalone deltas, exact shape parameters/transforms and collision flags for retained and added nonmacro shapes, and native floor/cap hits across every span versus its standalone scene. This gate is not a stock-rider validation, side-boundary guarantee, visual inspection, or phone test. Individual reservations remain those checked by each standalone gate.
