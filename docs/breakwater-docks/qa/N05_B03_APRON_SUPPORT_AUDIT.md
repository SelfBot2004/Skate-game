# B03 apron support and the reported residual

The saved audit reconstructs the two triangles per authored apron quad
from the exact float32 vertices Godot receives. The OGR union may be
used as a single coherent support cutoff; do not buffer it. Compared
with the authored slab union it adds 7.018e-6 m² and retains 8.895e-6 m²,
all from the representation of the same authored edge. The old
missing-floor point remains 6.999592 mm outside, as do all 2,075 controls.

The supposed interior residual is actually 1.268077 µm outside the
float32 support. Accumulating the same face's vertex coordinates with
float32 additions and division reproduces the exact native probe to
6.8e-14 m (decimal log truncation). Its mathematical centroid is inside.
The difference is a witness classification issue, not a reason to cut
away more old floor. In the next native harness preserve this actual
exterior point, require that every interior probe lies inside the
projected support after conversion to the engine's precision, and
prove very thin faces separately if they admit no representable
interior probe. Keep the existing exact exterior retention gate.

This is offline projected geometry only, not a new collision mesh or
a native-pass claim. Reproduce from the repository root:

```sh
q=docs/breakwater-docks/qa
/usr/bin/python3 "$q/n05_b03_apron_support_audit.py" | cmp - "$q/n05-b03-apron-support-audit.json"
```

## Exact face classification

The reproduced residual is slab 62, row 0, face 0 (zero-based).
Godot float32 conversion makes its first two vertices identical.
Its exact centroid is on the collapsed edge, not in an interior of
that face (it can still be within the union). The polygon has zero
projected area, so no interior sample is owed to it. Three authored
triangles collapse in total. Keep the exterior residual check.

The paired valid face, slab 62 row 0 face 1, has a representable witness
at (-195.03770446777344, -36.396793365478516), strictly inside by
0.544858 mm against its closest edge. This does not relax any guard:
discard only exactly degenerate XZ triangles from the interior-probe
list; positive-area faces still need verified interior probes.

```sh
q=docs/breakwater-docks/qa
/usr/bin/python3 "$q/n05_b03_representable_witness.py" | cmp - "$q/n05-b03-representable-witness.json"
```
