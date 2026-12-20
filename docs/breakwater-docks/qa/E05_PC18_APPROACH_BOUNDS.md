# E05 PC18: K3-18 full-width approach bounds

The 3.50 m K3-18 path shares a survey anchor with K3-07 at XZ
(−60, 82.5). At the E05 outer hard edges, the road kerb and its tapered
rise must be evaluated at the actual path crossing, not treated as a
uniformly lowered sidewalk. This screen projects 71 approach chords
at 50 mm lateral intervals onto the authored path, road and macro data
and checks the added area against 774 registered reservations in GDAL.

* Positive E05 edge: 0/71 chord averages exceed 5.3%; maximum 2.889%.
* Negative E05 edge: 70/71 exceed 5.3%; maximum 9.419% at E05 s45.366881,
  with 59.802 mm change over 0.634888 m. A straighter grade cannot
  fix endpoint clearance within the existing shoulder.
* On the 5 mm length grid the first mean-feasible connection needs up to
  1.16 m from the negative hard edge. Even that envelope comes within
  0.163 m of K3-07 and 0.304 m of K3-08, below the 0.40 m
  independent-construction guard. The approach cannot proceed alone.
* A 1.58 m screening envelope leaves 0.435646 m and 0.435161 m to
  W3-09/10, but occupies 0.063037 m² of K3-07 and 0.020447 m² of K3-08
  in the PC18 reservation. A deeper 1.65 m envelope fails W3 clearance.

Use 1.58 m only as a starting limit for a combined PC18/K3-07/K3-08/K3-18
grading and explicit one-owner plan, not a height guarantee or permission
to cut a held crossing. Preserve the old closure and real road support.
The output stores external overlaps and raw floating GIS residuals (including
tiny nonzero differences) and is not an exact emitted-footprint acceptance
test. No native candidate mounted, no stock test and no new credited length.

```sh
/usr/bin/python3 -B tools/breakwater_qa/e05_pc18_approach_bounds.py |
  cmp - docs/breakwater-docks/qa/e05-pc18-approach-bounds.json
```
