# W402 side mouth: source-exact grade and ownership screen

A candidate 3.25 m east shoulder uses all 14 original station rings
and all recovered original station/offset pins, starting on the macro at
u−4.50 and ending exactly at the old deck edge u−1.25. The cubic
Hermite section uses incoming macro derivative and existing −1.2%
deck crossfall derivative at the inner edge. Across 1,404
proposed triangles, maximum resultant XY-plane grade is
5.099439% (gate 5.3%). It occurs at
s13.5–13.75,
u-3.0 to -2.9375.

The 26 old pavement triangles remain protected, with
0.000000000000 m² intersection. The candidate
covers the 104 replaceable shoulder/kerb triangles' XZ region
(0.75005316 m²); uncovered original replaceable
area is 5.55111512313e-16 m². Its 9.750 m² transition
is on land and clears all 1,128 guards. Nearest actual old road cut
3.493083 m; nearest original
road cap 4.544381 m.

No geometry is installed. Treat the two lateral mouth ends as
protected grade returns outside the 2.50 m usable route; do not make
the untouched raised-kerb remainder an accidental rideable step or
fence bypass. Native construction must remove the exact 104 old source
faces, subtract newly occupied terrain from the original macro tile
once, preserve all untouched old pavement and old caps, and prove the
old/new interface and mouth-edge guard with actual emitted rays and
swept contacts. Check source ring equivalence after final float32
triangulation; the offline screen cannot authorize a native weld,
route opening, or metres.

```sh
/usr/bin/python3 -B tools/breakwater_qa/w402_east_mouth_grade.py |
  cmp - docs/breakwater-docks/qa/w402-east-mouth-grade.json
```
