# N05 campus public realm, closed preview

Open `res://examples/breakwater_r74/BreakwaterR74N05PublicRealmQA.tscn`.
This wrapper retains the existing N05 road, twin footways, service-verge
props and both physical end caps. It does not imply a new crossing, open
pedestrian route, functioning lighting circuit or change to a playable build.
The `PublicRealm.tscn` fragment requires the existing N05 fixture and service
furniture as siblings, at identity; do not nest the full preview in a map.

| Placement | N05 station (m) | Outer offset (m) | Existing source |
| --- | ---: | ---: | --- |
| CampusWestPauseSeat | 52.50 | 9.35 | Pack 07 modular street seat |
| CampusVergeLamp | 58.00 | 8.55 | A285 street lamp, unpowered |
| CampusEastPauseSeat | 64.00 | 9.35 | Pack 07 modular street seat |
| CampusEastPauseBin | 66.80 | 9.35 | A141 covered bin |

The two small pause clusters sit on the outer verge, not on either paved walk.
The first cluster reuses the existing nearby bin instead of duplicating it.
Seating and bins use the existing arrival-pocket anchor-pad and simple obstacle
shapes. The lamp has one column cylinder. All mounts require nine samples of
native formation at each valid point. All four must pass before any are added.

Models remain byte-for-byte unchanged. The
[seat provenance](../../../../art/bd04/premade_shared/modular-street-seat-lod.ASSET_SOURCE.json)
credits Stuart Attenborrow (CC0-1.0); the
[lamp and bin credits](../../../../art/bd04/roadside/service_verges/CREDITS.md)
credit Josh Dean and GurJas Studios (CC0-1.0).

```sh
godot --headless --editor --import
N05_PUBLIC_REALM_NATIVE=/tmp/n05-public-geometry.json \
  godot --headless --fixed-fps 60 -s tests/n05_public_realm_gate.gd >/tmp/n05-public.log
/usr/bin/python3 tools/breakwater_qa/n05_public_realm_layout.py \
  /tmp/n05-public.log /tmp/n05-public-geometry.json
```

The native gate compares old geometry and 205 surface probes before and after
mounting. The separate layout screen uses whole-asset bounds, actual cut and
cap polygons, prior service-verge bounds and the surveyed reservation register.
Neither check is a visual review, player-contact approval or Android profiling.
