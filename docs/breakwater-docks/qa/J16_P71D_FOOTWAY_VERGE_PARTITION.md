# J16 P71-D: positive pavement and nontravel verge

The straight 7 m footway draft leaves about 0.000503 m² of old fade
uncovered against the curved source-profile emulation. Reusing the
five original 25 cm projected station quads removes that gap without
stacking: all 2.249613 m² of old footway fade is replaced only once.
The emulated partition has zero area overlap with hard surface, kerb
toe, or retained verge. P71-D clearance is 0.659568 m; the planned
station 15.5 footway endpoint heights match the survey.

Raising only the footway leaves about a 99 mm step against the old
verge. A coordinated 0.65 m wide nontravel verge absorbs the height
inside the planned footprint: zero projected footway overlap, zero
old verge fade footprint difference, continuous shared edge in the
computed profiles, and the outer seam ties to macro terrain. The
emulated verge grade peaks at 15.492%. At the terminal cross section,
100.639 mm of fall would require 1.899 m to meet 5.3%, so the verge is
not counted as walking or skating width. No new kerb or access is
proposed across that verge. In the independent authored cap screen,
the combined proposal stops about 70 mm short of the existing panel,
with zero overlap. The unchanged panel still overlaps about 0.324 m²
of the older pavement downstream, preserving its intended closure.

This is an **offline f32-projected source-profile emulation**, not an
identity match to Godot's actual emitted shapes. The actual original
macro/footway/verge owners, hard seams, cap and native supports still
need independent capture and testing before a combined closed host.
No route, cap or credited pavement mileage changed.

```sh
/usr/bin/python3 -B tools/breakwater_qa/j16_p71d_positive_partition.py
/usr/bin/python3 -B tools/breakwater_qa/j16_p71d_positive_verge_screen.py
```
