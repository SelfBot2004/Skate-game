# E05 west / PC18 / K3-18 protected junction screen

The exact sampled road and surveyed K3-18 axes intersect at the nominal
PC18 point (-66.1, 91). This is not a near miss that narrower shoulders
can solve: the swept 7 m asphalt envelope alone overlaps 70.726 m² of the
PC18 reserve. The surveyed 3.50 m path itself overlaps 27.914 m² of asphalt
and 17.037 m² of its shoulders. X71-018 is listed directly in PC18 and
must be held with it; no unrelated guard falls within 0.40 m in this screen.

The [two-owner plan partition](e05-pc18-partition.json) is conservative:
one road-only surface and one crossover surface clipped out of both road
and path; never stack ribbons. Use actual native levels and one continuous
crossfall through the 38.983–42.983 held road interval. Include both dropped
kerbs, drainage, tactile interface and a continuous protected approach on
each side. The old E05 cap at the s31 hard end stays as-is. Do not mount
or credit this whole footprint until fixed native edges, collision,
swept and sight-line checks pass. No source geometry or credit changed.

```sh
/usr/bin/python3 tools/breakwater_qa/e05_pc18_partition.py | cmp - docs/breakwater-docks/qa/e05-pc18-partition.json
```
