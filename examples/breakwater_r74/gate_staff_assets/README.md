# Gate office and staff streetscape (opt-in)

Load `BreakwaterR74GateStaffAssetsQA.tscn` for five land-side clusters.
This is decorative kit integration, not a gate or driveway operation.

- B01 back-of-house check-in reuses AspectStudios' credited CC BY 4.0
  [security booth](../../../art/bd04/sketchfab/CREDITS.md). A plain plinth,
  two protective steel posts and original staff header mark the function.
- The adjacent Tevy [process mast](../../../art/bd04/freight/weigh/traffic-light.ASSET_SOURCE.json)
  has neutral opaque lenses and no emission. It does not direct traffic.
- Two short impact blocks reuse Amal Kumar's CC0
  [Concrete Road Barrier 02](https://polyhaven.com/a/concrete_road_barrier_02)
  from the supplied 07 street kit: one shields the rear of the booth,
  the other protects a staff-yard railing end. The single 905-triangle
  512px variant is only 83,932 bytes; it retains the original diffuse and
  shape. See the adjacent
  [asset-source manifest](../../../art/bd04/gate_staff/concrete-barrier-gate-lod.ASSET_SOURCE.json).
- B01 security and B02 administration have separate freestanding
  original signs. The north edge of staff parking P01 has an open-ended
  protective rail outside the parking bays and routes. No DfT images,
  regulatory labels, striping, or road-control signals are used.

Known limits: no Android performance measurement or stock ride claim.
No authored gate/road hold, parking bay, footway, stunt, playable menu
or asset bundle outside this proof scene is changed.

Verify:

```sh
godot --headless --editor --import --path . --quit
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/gate_staff_assets_qa.gd >/tmp/gate-staff.log
/usr/bin/python3 tools/breakwater_qa/gate_staff_footprint.py /tmp/gate-staff.log --verify
```

See [native collision and footprint evidence](../../../docs/breakwater-docks/qa/gate-staff-assets.json).
