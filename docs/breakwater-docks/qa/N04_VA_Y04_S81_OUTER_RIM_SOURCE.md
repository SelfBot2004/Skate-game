# N04 s81 outer perimeter pin capture

The read-only exporter uses the existing held coupon scene with automatic
staging disabled. Its 5 and 15 mm measurement envelopes enclose the moved
points of the two-facet screen; they are not proposed cutter edges.

It splits each ring edge at projected source collision triangle intersections.
It samples exact break points and each subsegment midpoint, with two more
probes 3 mm to either side. Keep the native owner, shape index, XYZ and normal.
An empty ray is not a height to interpolate. The original ten gate and
twelve external stop witnesses remain required.

    timeout 600 godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/n04_va_y04_s81_outer_rim_source.gd

Refine or reject sectors that cross the old footway, an unowned sliver, or
steep feather. Do not blend pins across owners. Recompute full 2D grades
with all retained perimeter heights fixed before a replacement trial.
The [full native capture](n04-va-y04-s81-outer-rim-native.json) passed
under pinned Godot 4.8. Both rings produced 12 subsegments: five feather,
seven macro, no footway hits at the midpoint, and one bilateral
macro/feather disagreement per ring. All 96 native rays hit, and the
established 10 gate plus 12 external stop checks passed.

Neither measured ring can be the fixed outer rim of the proposed patch.
The 5 mm and 15 mm rings contain respective feather edges at 6.12613%
and 6.12573%, already over the unchanged 5.3% cap before any interior
triangulation. A different perimeter must move its lock line off the
steep face, or a separately bounded feather regrade must place those
edges inside the correction. No geometry, closures or mileage changed.
