# W402: two true atlas diagonal pins in the real V3 mouth

The actual raw atlas diagonal here is x+z=−230; the nearby almost
parallel edges in previously clipped geometry are **not** the same
line. The [exact edge screen](W402_EAST_MACRO_EDGE_LATTICE.md) rules out
small rounding adjustments on fourteen pre-east fragment crossings.
It does identify two exact pins on the real diagonal:
(−371.2181396484375, 141.2181396484375) at the outside arm, and
(−373.69671630859375, 143.69671630859375) at the higher side.

The authoritative V3 payload reproduced by the exact cutter has 1,401
native input faces. In the offline revision, move the outside
pin by one Z ULP in its two incident faces, and split the one far-side
face at the other exact pin. With 1,402 faces, the binary32 maximum
grade remains 5.100274%, and the smallest projected face remains
0.000836280 m². The two new triangles have 0.004964 and 0.002846 m²
of projected area. This actual revised mouth footprint adds
4.77302819e−8 m² and returns 3.94415110e−7 m² to the retained macro.

The revision leaves zero old hard-pavement overlap or old repair outline
change, and no new intersection with the 1,128 checked reservations.
Both original cap polygons are clear (0.439997 m and 6.690006 m); the
nearby actual original 156 native observer positions are more than
0.450 m away from the changed region. The [initial boundary-only replay](w402-two-true-pins.json)
is the first step; [the exact mesh report](w402-exact-v3-two-pin.json)
is authoritative for the resulting mouth face set.

The retained macro partition, integrated native cage and stock probe
are still pending. Never apply the one-ULP correction as a second cutter
beside the old pin. Construct both sides using their common pinned edge;
keep all physical barriers installed. No road or footway length credited.

## Replay

Regenerate the same V3 payload as in [the V3 report](W402_EAST_MOUTH_V3_MACRO_REJECTION.md).
Both replay scripts check its exact SHA-256.

```sh
/usr/bin/python3 -B tools/breakwater_qa/w402_two_true_pins.py \
  /tmp/w402-east-v3.json > /tmp/w402-pins.json
cmp /tmp/w402-pins.json docs/breakwater-docks/qa/w402-two-true-pins.json
/usr/bin/python3 -B tools/breakwater_qa/w402_exact_v3_two_pin.py \
  /tmp/w402-east-v3.json /tmp/w402-pins.json |
  cmp - docs/breakwater-docks/qa/w402-exact-v3-two-pin.json
```
