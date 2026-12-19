# Occupied welfare façades

Load `BreakwaterR74OccupiedWelfareQA.tscn` for a separate, opt-in visual
study of occupied staff facilities. Three distinct building clusters,
seven premade fixture placements and three modest local work light
sources (plan asset A117, wall light):

- **B03 staff welfare:** two outdoor condensers on the blank east
  service face, for canteen/changing space; one safety wall lamp there.
- **B04 driver welfare and dispatch:** one condenser on the north
  utility wall, one downward light offset from the existing south door.
- **B15 staff training:** one classroom condenser on the west side,
  one localized wall light on the south face away from the entrance.

No new facade opening, glazing, active door, traffic control, shutter,
road mesh, stunt line, aircon electrics, APK or default game changes.
The three shadowless beams point downward and away from the wall.
They are not a verified Android/night look or code-compliance assertion.

Sources are the supplied 06 Pack, **Exterior Aircon Unit** by
Monsta3D and **Security Light** by Maximilian Schuster, both Poly Haven
CC0 1.0. See the exact author/license/source and derivative hashes in
`art/bd04/premade_shared/`. These are the same shared mesh variants used
elsewhere, without duplicate binaries. The wall plates are small
original mounts; their only intentional contact is the witnessed host
wall, not a new floor or traversable platform.

```sh
godot --headless --editor --import --path . --quit
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/occupied_welfare_assets_qa.gd >/tmp/occupied-welfare.log
/usr/bin/python3 tools/breakwater_qa/occupied_welfare_footprint.py \
  /tmp/occupied-welfare.log --verify
```

See [native mounting, collision and clearance evidence](../../../docs/breakwater-docks/qa/occupied-welfare-assets.json).
