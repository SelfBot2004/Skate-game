# W402: the rejected source sleeve reaches the south cap, not the toe

The pair of original physical faces 19071/19072 has zero overlap with the
old footway toe cut or the north cap. Its overlap with the original south
cap is 0.0000082393 m², explaining the earlier combined keepout failure.
None of the pair's original edges longer than 0.1 m has an interior
binary32 pin on its exact line; their actual captured planes are also
different. Do not trim them by separately rounding cap or source edges.
The original south cap, toe and north cap remain unchanged.

```sh
/usr/bin/python3 -B tools/breakwater_qa/w402_cap_rail_bound.py |
  cmp - docs/breakwater-docks/qa/w402-cap-rail-bound.json
```
