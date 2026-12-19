# Warehouse service-entry wall luminaires (A287)

`WarehouseWallLights.tscn` mounts eight premade fixtures, two on each
service face of B17 (south), B18 (south), B19 (east) and B20 (north).
`WarehouseWallLightsQA.tscn` is a standalone view of the group with
the existing Pass 2 assembly. For a combined asset pass, mount the
fixture scene, not this wrapper; keep the single existing terrain.

The chosen heights and lateral positions clear the original doors.
Each bracket fits the real LeftJamb or RightJamb in Godot and each
housing has a small static collision box, well above the grade.
Unpowered visual fittings only: no moving apparatus, light emitter,
live electrical connection, sign, or change to a closure, passage,
traffic rule, original wall collider, or playground route. Uses the
shared [CC0 Pack 06 Security Light](../../../art/bd04/premade_shared/SECURITY_LIGHT_CREDITS.md)
by Maximilian Schuster.

## Verified on the Pass 2 host

[Native and layout evidence](../../../docs/breakwater-docks/qa/warehouse-wall-lights-native.json):
13,167 of 13,167 Godot checks, all 72 wall support rays, all
787 inherited collision fingerprints retained, eight new compact
housing shapes only, and unchanged road/protected-access column samples.
The independent footprint run evaluated 891 reservations per
fixture, including 34 existing cap footprints. The nearest external
reserve is 0.838 m away and minimum headroom is 3.040 m. No device or
playable verification is implied.

## Reproduce

```sh
godot --headless --editor --import --path . --quit
WALL_LIGHT_NATIVE_AUDIT=/tmp/r3-wall-light-footprints.json godot --headless \
  --disable-render-loop --fixed-fps 60 --path . -s tests/warehouse_wall_lights_gate.gd \
  >/tmp/r3-wall-light-gate.log
/usr/bin/python3 tools/breakwater_qa/warehouse_wall_light_layout.py \
  /tmp/r3-wall-light-gate.log /tmp/r3-wall-light-footprints.json
```
