# W402 first-leg footway screening

The proposed W402 s1.75–9.50 leaf is not an independent fit. The
2.50 m surveyed deck plus 0.25 m side ties and 1 m end blends occupies
29.25 m². Its formation overlaps the original native W402LowerFootway
cut and cap footprint by 4.499990 m², and the J23 junction hold by
0.150080 m². It clears the exact J23 pad by 2.462277 m and its nearest
panel reserve by 2.622277 m, so the hold conflict is not an overlap with
the pad itself. Existing exact road cuts and caps are 0.213721 m and
0.313798 m away respectively, below the unchanged 0.40 m gate.

Of the quarter-metre alternatives contained in the requested interval,
s2.75–4.50 is longest with the unchanged 1 m blends and 0.40 m gate.
The 1.75 m hard leaf has 0.468445 m minimum plan clearance across 1129
guards. It is too short to justify an isolated preview. A useful longer
connection requires a coordinated one-owner W402 approach, retaining the
existing hard path and the J23/road holds; do not layer a second
collider on the existing W402LowerFootway envelope.

This is an OGR plan screen, guarded by the existing native exported W402
and road footprints, plus the exact published J23 formation and
conservative terminal thickness. Nothing was mounted or installed.
Both baseline footprint replays passed; no metres, route, or gameplay
approval is credited.

```sh
/usr/bin/python3 tools/breakwater_qa/w402_lower_extension_screen.py |
  cmp - docs/breakwater-docks/qa/w402-lower-extension-screen.json
/usr/bin/python3 tools/breakwater_qa/j23_pad_export.py --verify
/usr/bin/python3 tools/breakwater_qa/west_footway_footprints.py \
  docs/breakwater-docks/qa/west-footway-native-footprints.json --verify
```
