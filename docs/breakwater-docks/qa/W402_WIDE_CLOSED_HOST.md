# W402 wide join: corrected full held collision replay

The wider test overlay passed all **983** checks in the inherited
Breakwater R7.4 Godot host, with zero script or resource load errors.
The source fixture, active guards and capsule size were unchanged.
The [first run](W402_WIDE_FIRST_HOST_CLEARANCE_DIAGNOSIS.md) had tested a
board-sized capsule inside the intended outside fence footprint.
The revised runner samples the actual clear interior and separately
requires the three fence hits as negative controls. Board-clearance
samples are 50 mm apart on all three stations, both directions.

The overlay checks the seven exact original macro-face IDs before
the swap. All 156 archived floor controls were visited, the eight
inherited hold records remained active, and the six temporary cage
panels passed physical ray/capsule checks. The two old cap polygons
and their two-way collision stayed exact. GDAL's projected cage audit
matches the checks from the emitted native footprints byte for byte.
Only the disposable host's 14 embedded image derivatives and sidecars
were restored. The default map and source assets were not changed.

[Closed host result](w402-wide-closed-host.json).
Pinned Godot 4.8.stable.official.6b1d9928d, fixed 60 Hz. Replay steps
are in the first-run diagnosis linked above. The pass validates
floor and board-room collision with inactive routes, not stock-rider
handling, visuals, connected mileage, or Android.
