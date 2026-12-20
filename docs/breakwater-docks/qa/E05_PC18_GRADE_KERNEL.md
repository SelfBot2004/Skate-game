# E05/PC18 complete kerb opening and native one-owner grade kernel

The historical authored-grade scan stopped at s38 and s44. The oblique
K3-18 corridor extends past both limits. The corrected GDAL sweep samples
both full 160 mm kerb bands at 20 mm lateral and 5 mm station spacing.
Use paired openings **s41.035–45.225 on the negative side** and
**s36.740–40.930 on the positive side**. The prior narrower openings
must not be used in an installation candidate.

A 4.50 m cubic recovery would now extend to s49.725. Reapplying the
shoulder taper over the longer extent introduces 0.260466 m² of K3-07
overlap and is rejected. The tested alternative integrates a trapezoidal
rate of rise with 0.55 m ramps (continuous first derivative), restores
120 mm over 3.28 m and fits within the previously screened s31–48.505
plan envelope. It changes neither asphalt crown nor hard plan width.

The isolated Godot fixture emits all 7 m asphalt, both kerbs and both
1.8 m footways as one native collision shape. Triangle centroid rays
check sole expected ownership and grade. Godot 4.8 passed 34,283
assertions, including 16,968 native rays (worst height residual
0.043154 mm); the peak kerb grade was 4.715681%, under 5.3%.
The lower start matches
three authored s31 elevations (crown, asphalt edge, full kerb), not
the actual old collider. Both kerb openings stay flush. No macro
feather, actual old s31 barrier, exterior path weld or crossing holds
are mounted here. The actual old owner extends beyond its s31 hard
end via a 1.25 m terminal fade. Do not overlay it with the candidate.
A full host must retain the old hard floor and all cap/hold witnesses,
integrate the terminal fade once, retain the fixed shoulder taper,
and prove both exterior approaches meet the actual boundary. No new
metre credit or route opening follows from this kernel.

```sh
/usr/bin/python3 tools/breakwater_qa/e05_pc18_grade_kernel.py --audit
/usr/bin/python3 tools/breakwater_qa/e05_pc18_grade_kernel.py >/tmp/e05-sections.json
E05_GRADE_SECTIONS=/tmp/e05-sections.json godot --headless --path . \
  --disable-render-loop --fixed-fps 60 -s tests/e05_pc18_grade_kernel.gd
```
