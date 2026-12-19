# South Basin quay dressing

Instance `SouthBasinQuayDressing.tscn` at identity as a direct child of a
Breakwater R7.4 district preview. The package is positioned at the exact
south bank of the preview basin (quay edge z290), for these staged uses:

- A standby tug aligned along the bank, with two lines to the mooring
  modules and fenders below the coping. Four matching Tevy bollard modules
  form the wall run; a separate Tevy ladder recess is at the end. No ascent,
  boarding or traversable water access is invented here.
- A ship-to-shore crane with four separate service bearing pads and
  foot colliders in a dedicated apron. The long boom overhang is visual,
  not a single obstructive collision volume across the apron.
- Duty spares in one ISO container and spaced service equipment stations:
  parked forklift, contained drum pallets, lashing rack and twistlock bin.
  Static coarse solids stay inside the equipment footprints.
- No collision touches the measured walking strip x67–90 m, z291–292.2 m.
  The parent preview still owns the floor and all closures; no terrain,
  street, barrier, intersection, ride settings or default entry point changed.

New model sources and pinned compatible LOD2 bytes are documented in
[`art/bd04/quayside/CREDITS.md`](../../../art/bd04/quayside/CREDITS.md).
To reproduce from the normal Godot project root:

```sh
godot --headless --editor --import --path . --quit
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/south_basin_quay_dressing_gate.gd >/tmp/south-quay.log
/usr/bin/python3 tools/breakwater_qa/quayside_placement_audit.py /tmp/south-quay.log
```
