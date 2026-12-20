# W402 east: V3 cutter 27 creates an exterior support gap

The compact pinned Godot replay starts with actual original pre-east
polygons captured read-only from cell x[-375,-370], z[140,145] in the
original host, and a separate unmodified atlas control. Their initial
heights differ: 0.974364638 m versus 0.974364519 m, so the atlas sample is
not substituted for the actual original. The witness uses the existing
s12.25/u-4.756173 plan and Godot XZ (-370.939147949, 142.127304077).
The full-host original ray recorded MacroFormationCollision face 19073;
compact local face indices are not full-host indices.

A ray hits in the original and after prefix 26; it first misses after
zero-based V3 cutter 27 and stays missing through cutter 120. The
determinant check uses rational numbers representing the exact binary32
positions after the same native clip and fan routines. Before 27 one
nondegenerate projected fan covers the point. After 27 none does, and
the nearest emitted fan is **1.037312 µm** away in projection (OGR). Cutter
27 is **0.357955489 m** away and strictly excludes the ray by exact
mixed orientation signs. This is projected geometry loss during the
successive float32 clip, not a ray hitting a backface or merely a facet
being removed by the native fan-area cutoff.

Use one subtraction of the full V3 cutter union per actual original
source polygon, preserve immutable source outside faces, then verify
the complete protected exterior and single-owner new surface. This
diagnostic is not a native host pass or route opening.

```sh
q=docs/breakwater-docks/qa
godot --headless --path . --fixed-fps 60 --disable-render-loop \
  -s tests/w402_v3_atlas_trace.gd -- "$q/w402-v3-atlas-trace-input.json"
# Extract the W402_V3_ATLAS_TRACE JSON or use its compact checked-in excerpt.
/usr/bin/python3 -B "$q/w402_v3_atlas_projection_audit.py" \
  "$q/w402-v3-atlas-trace-native.json"
```
