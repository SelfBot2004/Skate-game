# N04 / VA-Y04 closed source portal splice

Open `N04VAY04ClosedPortalsQA.tscn` directly in a Godot 4.8 review session
after importing the project. This is an isolated engineering fixture, not a
replacement terrain, gate release, new ledger row, or APK change.

The floor includes original source tiles s60–65 and s76–83 from the actual
checked-in N04 `_basin_build` generator. The tile import fails closed if the
1008 source triangles do not match the fingerprint screened by GDAL/OGR.
The west footway detour now meets the **original physical floor** at s62 and
s81 rather than terminating at stand-in portal coordinates.

OGR removes the ramp footprint once, only from old `RightFootway`
(8.204991 m²) and `RightFeather` (2.791939 m²) faces. It changes 74 original
triangles, keeps 934 unchanged, and interpolates split perimeter heights
on exactly the original triangle planes. This is the measured hard-surface
cut, not the wider 13.3621 m² construction allowance. No original
carriageway, kerb or eastern footway triangle is cut. The emitted path
and carriageway share one collision owner in this specimen; no original
driveway, T-grade or previous cap is stacked on a new collider. The test
runs the previous isolated specimen first and compares its exact floor
array, all six stop transforms and each prior stop size against the new
scene. Both directions still hit all six original stops.

The surveyed route and existing footprint exclusions remain unchanged.
Replacing the west verge in the full district needs an integrated macro
cut and terrain feather, full VA-Y04 gate geometry, retained outside
legacy road stops, and the stock rider/vehicle acceptance. Do not apply
this fixture as a map overlay or claim metres or a route opening from it.

## Reproduce

```sh
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_walk.py --verify
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_walk.py --native --verify
godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/n04_va_y04_portal_source.gd \
  | sed -n 's/^N04_VA_Y04_NATIVE_SOURCE //p' >/tmp/n04-va-y04-native-source.json
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_portal_trim.py /tmp/n04-va-y04-native-source.json --verify
godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/n04_va_y04_portal_splice_gate.gd
```

Pinned Godot 4.8 passed 961 checks. 38 same-owner pairs straddled the two
old walkway tie lines, with maximum 0.005305 mm height change across 6 mm.
432 native N04 asphalt probes stayed within 0.000194 mm of the old
triangle planes. All 12 prior-stop rays hit.
