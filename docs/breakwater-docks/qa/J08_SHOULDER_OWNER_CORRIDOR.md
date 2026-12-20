# J08 narrow restored shoulder corridor

Pinned source f969921fd17574b138d634efdedebbbdae35b11b; requires the
published-or-staged J08 exact crease pin report from f6916f4. Offline
actual native-input GDAL/OGR, WKB triangulation and explicit world
float32; no engine mounting or change to any release.

Whole-face restoration of 31760–31765 fails because 31765 by itself
intersects hard carriageway by 0.861293112 m². Faces 31760–31764 have
zero hard intersection. An independent route screened 2,792 exact
boundary variants across four shoulder-only clusters (not a tolerance
change). With all five restored whole, 46 of 1,030 preserve the full
hard footprint, avoid the protected coupons, and cut no new area.
The smallest selected route uses an inboard 10 mm offset along the
existing carriageway direction, taper pins 15→23, and returns only
0.020525208 m² of outer feather. The original hard road is untouched,
not assigned to underlying old terrain.

In the locally affected original domain the chosen shared partition
has zero projected holes, cutter and pair overlap; the nonzero excess
is measured, not accepted: 1.951476215e-9 m² near the footprint corner
(-86.5824966430664,323.2025146484375). Original source-plane crossings
fall from nine to six. Using the correct geometrically ordered
inward XYZ terminal hinges retains those shared metrics. With the
combined boundary, per-source triangulation has zero pair/cutter
overlap and only two float32 triangles reaching beyond their assigned
old projection, but leaves 5.389447327e-6 m² holes and positive
1.951473731e-9 m² excess. Therefore none of the variants passes the
entire projected/height gate. Preserve the literal witnesses and old
caps; do not mount or count road metres from this test.

Reproduce after the deterministic J08 crease pin report is available:
```sh
/usr/bin/python3 -B tools/breakwater_qa/j08_cluster_corridor.py \
 docs/breakwater-docks/qa
```
The tool exits zero to print bounded results, not to approve the
geometry. Required upstream report: j08-native-crease-pins.json.
