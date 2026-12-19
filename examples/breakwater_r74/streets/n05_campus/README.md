# N05 campus service verge

The closed N05 campus access now has five hand-placed existing models: two
inspection covers, two covered channels and one pedestrian litter bin.
The verge serves the campus frontage but does not imply an open road,
pedestrian crossing, functioning below-ground drainage or traffic control.
The bin has one simple cylinder collider; the shallow castings are visual
only and do not create rideable bumps. All five hosts must find stable native
macro ground before any instance is added.

* A015: two `drain.glb` cover instances, Ellis Rogers-Byrne, CC BY 4.0,
  as adapted and credited in [Sketchfab credits](../../../../art/bd04/sketchfab/CREDITS.md).
* A013: two `covered-drain-channel-lod2.glb` channel instances, Tevy,
  CC0 1.0, existing Pack 11 derivative; see [roadside credits](../../../../art/bd04/roadside/CREDITS.md).
* A141: one `metal-trash-can.glb` bin, GurJas Studios, CC0 1.0,
  existing Poly Haven Pack 07 adaptation; see [service-verge credits](../../../../art/bd04/roadside/service_verges/CREDITS.md).

Open `res://examples/breakwater_r74/BreakwaterR74N05CampusFurnitureQA.tscn`.
This is a standalone N05 preview, not an additional macro to nest in the
whole-district fixture. The two original physical caps and the original
carriageway, dual footways and playable build are unchanged.

From a clean checkout:

```sh
godot --headless --editor --import
N05_CAMPUS_FURNITURE_NATIVE=/tmp/n05-camp-geom.json \
  godot --headless -s tests/n05_campus_furniture_gate.gd >/tmp/n05-campus-furniture.log
/usr/bin/python3 tools/breakwater_qa/n05_campus_furniture_layout.py \
  /tmp/n05-campus-furniture.log /tmp/n05-camp-geom.json
```

The independent geometry screen consumes the native Godot cut and cap
polygons; verify for each proposed placement before moving it.
