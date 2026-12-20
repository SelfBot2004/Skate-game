# W6-B03 held footway

Two separately capped, 2.00 m clear footways with 0.16 m kerbs occupy
survey stations 2.10051865–18.60051865 and 51.85051865–57.85051865.
The GDAL screen checks 2,320 registered footprints and protected
witness points. The closest guards are ACC-B03 (0.447847 m)
and E01 (0.414888 m) respectively. Both paths remain physically
closed at both ends; no connection or road release is approved.

The opt-in map mounts the existing W6-B04 fixture before adding either
W6-B03 section. The test checks 72 dedicated rays on the prior W6-B04
deck, then compares all original approach and outside control hits before
and after both sections are mounted. It also compares 120 road floor
samples and the footprints of 80 prior closures, and tests every new
section and panel separately. The first trial's dedicated-deck counter
included later threshold probes; the rerun separates these counters
without dropping any retained-floor comparison.

```sh
/usr/bin/python3 tools/breakwater_qa/w6_b03_walk_screen.py | cmp - docs/breakwater-docks/qa/w6-b03-walk-screen.json
timeout 600 godot --headless --path . --fixed-fps 60 --disable-render-loop -s tests/w6_b03_walk_gate.gd
```
