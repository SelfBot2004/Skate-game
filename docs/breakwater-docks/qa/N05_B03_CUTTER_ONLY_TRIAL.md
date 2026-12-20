# N05 / B03: mounted cutter-only diagnostic

This diagnostic uses the same curved-apron cut and the same mounted N06
QA scene, but never creates apron collision. The exact protected controls,
0.05 mm height tolerance, and 0.00005 per-component normal tolerance remain
unchanged. Each differing sample records original and cutter-only hit
owner, height, normal, physical shape node and hit X/Z. Each residual
interior sample includes its exact X/Z and physical hit.

Run with official Godot 4.8 and GDAL Python from an imported checkout:

```sh
q=docs/breakwater-docks/qa
/usr/bin/python3 "$q/plan_n05_b03_curved_apron.py" >/tmp/b03-no-apron-input.json
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s "$q/n05_b03_cutter_only_trial.gd" -- /tmp/b03-no-apron-input.json
```

The diagnostic runs in an isolated SceneTree. It does not open the B03
entrance, credit any pavement or alter shipped collision.

## Mounted result

The test rejected the cutter with exit 1 before adding an apron. All 13
protected mismatches and the interior residual are present without one.
The absent protected control at (-195.991170, -37.371924) originally hits
macro tile `@CollisionShape3D@15` at y=0.895266 m. The remaining interior
hit is also on that tile at (-195.027603, -36.396591), y=0.894301 m.
The other 9,173 interior hits vacated. The cutter is sufficient to produce
both failure modes; replacing the apron mesh alone cannot fix either.

See [native evidence](n05-b03-cutter-only-trial.json). Next, isolate the
original faces of this tile and subtract the unified footprint once per
face, preserving untouched faces before rerunning the same controls.
