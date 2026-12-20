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
