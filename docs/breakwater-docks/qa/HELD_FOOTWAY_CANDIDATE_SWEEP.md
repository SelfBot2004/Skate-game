# Batch screening for separately held footway interiors

This offline GDAL pass scans authored straight path legs for
uncredited interiors. It steps at 0.25 m, leaves at least 1.25 m
at each survey bend, protects another 1.25 m beyond each candidate
end, checks a 0.25 m shoulder beyond both clear edges, and requires
0.40 m clearance to the checked original reservations. Known
credited plan station ranges are excluded with clearance. Alignments
with unsliceable world-axis or whole-route evidence are conservatively
skipped. Surfaces outside the authored raster are listed separately;
source centreline slope is not a native collision check.

The include-shared option also checks registered parking or skate
corridors as separate controlled walkable test candidates, not as
connected pedestrian or skating approvals. Results are starting points
for native owner and barrier gates, **not built or credited lengths**.
The archived narrowed view records the W3-10 and K3-18 leaves plus
higher-ranked western survey options. Shorten or reject any candidate
that does not preserve the actual inherited owners and caps.

```sh
/usr/bin/python3 -B tools/breakwater_qa/held_footway_candidate_sweep.py \
 --include-shared --only W3-10 K3-18 K7-03 K7-02 --limit 18
```
