# B03 once-per-source-face reducer

Generate the original curved plan and extract a small native face window
around the two failed witnesses from the unmodified opt-in N06 host.

```sh
q=docs/breakwater-docks/qa
/usr/bin/python3 "$q/plan_n05_b03_curved_apron.py" >/tmp/b03-plan.json
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s "$q/n05_b03_source_faces.gd" -- /tmp/b03-faces.json
/usr/bin/python3 "$q/n05_b03_single_face.py" /tmp/b03-plan.json /tmp/b03-faces.json
/usr/bin/python3 "$q/test_n05_b03_single_face.py"
```

The reducer unions the existing cutter slabs with OGR, performs one
difference per overlapping source triangle, and uses GEOS constrained
Delaunay triangles for the retained region, including holes. Every new
vertex is lifted onto its original source plane. Unchanged face indices
are not emitted. The two reducer unit tests cover a hole, area preservation,
lifting and preservation of the original exterior witness.

This is a diagnostic reducer, not a replacement tile or a native pass.
A full-tile replacement must test all original 2,075 protected controls
and 9,174 interior checks in the no-apron host before adding the apron.

## Exact source-window result on c95e670d

The reduced Godot extractor retains the N06 terrain plus its exported
NodePath prerequisites and runs the unchanged inherited cuts in a 6×6 m
window. The stock source tile is still `@CollisionShape3D@15`. Two rays
match the original full-host witness heights/normals within the original
tolerances (the old floor at 0.895265579 m; the residual's original
floor at 0.894302368 m). The intentionally reduced distant LU02 and
combined Y04 features report missing surfaces outside this window.
This is not a full-host pass.

The [source faces](n05-b03-local-source-faces.json) and [offline
difference](n05-b03-single-face-evidence.json) retain all 579 protected
exterior samples falling on modified faces, checking all exterior area
in addition to the ray points. Polygon symmetric difference is at most
1.10e-12 m² and cutter leakage at most 1.55e-13 m². The old missing floor
point is outside the cutter by 7 mm and is retained in the offline mesh.
Crucially, the prior residual is also outside the exact cutter, by
0.832 μm. Keeping it is correct for exact subtraction. Resolve this
cutter-versus-apron witness mismatch before attempting a full no-apron
native replay. No replacement geometry is installed and nothing is opened.
