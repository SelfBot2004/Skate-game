# W3-08 held east footway interiors

Two disjoint and independently end-capped interior cuts follow the original
W3-08 survey: s39.87570384968221–45.87570384968221 on the straight leg
(6.00 m), and s46.87570384968221–55.62570384968221 on the diagonal
(8.75 m). Each provides 2.50 m clear pedestrian deck plus 0.16 m per kerb.
The corner gap remains untouched and closed. No crossing, road or rider
release is implied, and the default map is unchanged.

The OGR audit compares the source footprint and four physical panels with
the exact original alignment, the other segment and 902 protected
footprints. The straight deck's closest reservation is ENV-RT09 at 0.414 m;
the diagonal's closest is K3-09 at 0.463935 m. The two deck footprints are
0.343036 m apart; that plan measurement is not a connection.

```sh
/usr/bin/python3 tools/breakwater_qa/w308_walk_screen.py | cmp - docs/breakwater-docks/qa/w308-walk-screen.json
godot --headless --path . --fixed-fps 60 --disable-render-loop -s tests/w308_walk_gate.gd
```

Use an imported checkout with Godot 4.8. The separate
`examples/breakwater_r74/w308_walk/W308WalkQA.tscn` scene does not alter the
original 80 road holds, road surfaces or surveyed entrance reservations.

Mounted fixed-60 native test: 1,505 assertions passed; all 80 old
road caps, 120 road floor samples and 122 exterior/approach samples stayed
unchanged. Both panels on each span passed 56 bilateral hits. The combined
native length is 14.749998 m (14.75 m exact survey credit). No rider/Android test.
