# N04 s81 exact flank breakpoints

Rather than approximate each lateral rail with regular 50 mm stations, insert
the actual hard-walk boundary breakpoints and all intersected native face
breakpoints along the fixed macro return. Both candidates now use 44 triangles.
With the wider x=-80.55 draft, OGR hard intersection falls to
2.30e-15 m² (numerical-scale, not a native proof) and two-dimensional gradient
is at most 4.490297%. The narrower x=-80.45 alternative reports zero hard
intersection and 5.153690%. The pre-existing 3.101815e-6 m² unsupported area
remains and both longitudinal ends are unjoined. This is not collider approval.

Run against the original held native export; use the optional z range only
when the supplied source proves coverage over the whole proposed interval.

```sh
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_exact_lateral.py \
  docs/breakwater-docks/qa/n04-va-y04-s81-source-faces-native.json |
  cmp - docs/breakwater-docks/qa/n04-va-y04-s81-exact-lateral.json
```
