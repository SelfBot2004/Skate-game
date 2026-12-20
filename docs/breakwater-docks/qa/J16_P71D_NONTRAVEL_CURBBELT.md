# J16 western edge: bounded nontravel transition

The [native half-face proof](J16_P71D_LITERAL_HALF_FACE.md) found a
split that could not cover all of the nominal walking surface on its
unchanged original plane. A new screen separates the required walking
surface from the narrow edge that can carry a steep nontravel transition.

The largest sampled grade bound to the nearest unmodified protected
edge is 26.293%. At s11.00, u3.16 the height difference is 68.249 mm
across 259.568 mm. That cannot meet the existing 5.3% walking grade
over that distance; do not count the edge as extra usable width.

A 150 mm allowance around the rejected piece yields a 2.821736 m²
candidate envelope including the original nominal piece. It clears
P71-D by 0.509568 m and the original cap by 1.791488 m. It has no
overlap with planned hard roadway, stays 9.997 mm outside it, and
stays 0.471763 m from the nearest captured s14.25-or-later anchor.
The narrow transition overlaps 0.628942 m² of the explicitly approved
toe reserve and would have to replace it, never stack a second
collision surface on top. The 160, 200 and 250 mm alternatives
all intrude on the hard reserve and are rejected.

The [recorded screen](j16-p71d-nontravel-curbbelt.json) is offline.
Literal one-owner trim, exact shared source edges, full 1.80 m walking
width, and native contact remain to be verified. Nothing is installed
and neither the road nor the footway gains credit.

```sh
/usr/bin/python3 -B tools/breakwater_qa/j16_p71d_nontravel_curbbelt.py
```
