# N04 s81 combined isolated draft, no host weld

The native-packed lower corner, existing middle, and upper corner form
one 3.971941 m² projected polygon with no internal hole. All three component
pairs have exactly zero projected overlap in OGR. There is no cap overlap.
The old hard footway intersection is 1.278196e-7 m² after float32 packing;
this is not accepted as an exact installed cut. The lower macro rim still
contains the known 0.99961 µm uncovered source interval. Neither issue
is resolved by the geometry preview.

The middle source needed one redundant packed XZ row merged; both
endpoints are identical in native XZ and maximum height difference is
0.029802 µm. The two exact pinned transverse end rows are retained.
All 1,502 compact Godot checks pass with 400 lower, 30 middle and 1,008
upper triangles. The two 3D seams each have exactly one incident edge
per side. All 54 native seam rays hit the one draft owner (maximum
0.063733 mm Y deviation, including the ±2 mm offsets). Four protected
controls hit the original owners and remain untouched by the draft.
The named old central void is truly empty in the reduced original mask
and hits the combined owner at the predicted height to 0.000101 mm.

The reduced owner masks are deliberately separate; this does not
prove production clipping, the actual macro rim, outside floor retention,
or physical gate stops under a changed mesh. Next rebuild the middle
hard rim using only exact original hard-side vertex pins, resolve the macro
return at its captured source edge, cut each affected original macro or
feather face once, and preserve all original hard, cap, gate and reserved
controls in the opt-in fixture. No route or mileage credit.

```sh
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_combined_projection.py |
  cmp - docs/breakwater-docks/qa/n04-va-y04-s81-combined-projection.json
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/n04_s81_combined_compact.gd
```
