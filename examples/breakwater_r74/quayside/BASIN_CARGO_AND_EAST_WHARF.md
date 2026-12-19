# H04 cargo berth and east-wharf maintenance line

`BasinCargoAndEastWharf.tscn` mounts at identity on the same surveyed
Breakwater district preview as the first South Basin asset patch. These are
two additional, independent locations.

- **H04, PROP12, PROP14:** one loaded coastal cargo freighter aligned inside
  the H04 water reservation, with matching hand-placed wall furniture
  and four visual rope segments forming a fore and aft lead. The hull
  is scaled to its plan envelope and actual −2.50 m harbour level. The
  scene does not implement G01–G04, add climb/board collision or sample
  a replacement water level.
- **East edge near B18:** four premade rail segments in one contiguous
  40 m line, with lashing rack, twistlock bin and return-drum pallet
  outside the rail work surface and all four remain separate from the
  South Basin crane apron. Rails are inactive scenery; only the three
  land-side props get close-fitting static collision. The crane line
  has no scheduling/rolling logic.
- Both sets preserve all existing terrain, playable routes and closures.
  Source assets and compatible binary pins are in
  [basin cargo credits](../../../art/bd04/quayside/BASIN_CARGO_CREDITS.md).

Verify from repository root after Godot import:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/basin_cargo_east_wharf_gate.gd >/tmp/east-wharf.log
/usr/bin/python3 tools/breakwater_qa/east_wharf_placement_audit.py /tmp/east-wharf.log
```
