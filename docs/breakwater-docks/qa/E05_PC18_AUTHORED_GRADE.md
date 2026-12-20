# E05 PC18 authored grade constraint

**Update:** The old kerb scan clipped both openings. Use the
[corrected native grade kernel](E05_PC18_GRADE_KERNEL.md) for the
full kerb aperture and its shorter recovery; the wider trial was rejected.

This is a grade screen for a future single-owner crossing, not a new path or
native collision proof. Match the existing E05 generator at s31: crown
0.5488 m, asphalt edges 0.4812 m and full kerb 0.6012 m. Keep the current
physical end panel. The nominal K3-18 crossing is at surveyed height
0.517276 m. Retaining the E05 eased crown (2% shoulders) and dipping the
kerbs sets the flush path-edge midpoints to 0.444832 m and 0.454128 m.
The report records original K3-18 survey tie points on both sides; their
straight-line average grades are only a screening bound, not proof of a
clear or continuous approach.

The actual oblique 3.50 m corridor needs kerb openings at s37.995–40.925 and
s41.040–44.005 (5 mm outward-rounded station sample), reaching ~0.99 m
before and ~1.02 m after the registered s38.983–42.983 hold even before
recovering the kerbs. So a pad clipped to that held extent cannot work.
Use both openings in one grade owner and retain the hold; do not move any
existing caps or turn this draft into an approved crossing. A 4.50 m
cubic recovery of each 120 mm kerb reaches a sampled 4.320% longitudinal
edge grade, but extends as far as s48.505. This is 4.272 m beyond the prior
s44.233 partition, and must be re-screened with actual terrain and reserve
geometry. Recheck full approach clearance and drainage; the grades do not
certify pedestrian accessibility or structural safety.

```sh
/usr/bin/python3 tools/breakwater_qa/e05_pc18_grade.py | cmp - docs/breakwater-docks/qa/e05-pc18-authored-grade.json
```
