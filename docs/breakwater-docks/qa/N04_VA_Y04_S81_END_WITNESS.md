# N04 s81 transverse end locks and exact void witness

Four independent direct locks at each end of the x=-80.65 draft fail against
the captured old planes. At z220.20–220.35, at least 0.647644 m of each
fixed edge exceeds 5.3% (worst 6.314799%). At z223.00–223.15,
at least 0.251102 m exceeds the same limit (worst 17.022803%).
A symmetric lock would therefore fail at both ends. Moving only the straight
outer macro edge does not change the steep planes crossed near the walk.
No captured tie-in cap has positive overlap with the draft.

The 3.101815e-6 m² unsupported source pocket has one strictly interior
float32 probe, no old projected collision owner and exactly one projected
draft owner (triangle 67, sample height approx 0.237299 m). It sits about
0.379 m from the protected hard walk and 1.862 m from the captured tie-in
caps. Retain it as a named test for a one-owner replacement: old scene must
have no hit on the old owner within the bounded test, replacement must have
one hit at its drafted height, and protected controls must remain unchanged.
Do not subtract a hole from the new deck, add a second support patch, or count
this geometric classification as a mounted result.

The grade and lock data are offline. No source geometry, collisions or
holds changed; no road or footway credit.

```sh
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_end_witness.py |
  cmp - docs/breakwater-docks/qa/n04-va-y04-s81-end-witness.json
```
