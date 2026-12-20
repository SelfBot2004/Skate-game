# Lower macro gap: packed edge-pin limit

Within the confirmed original macro band, binary32 X spacing is 2^-17 m
and Z spacing is 2^-16 m. Converting all three original endpoints to
integer lattice coordinates is exact. A segment with integer displacement
(dx,dz) has gcd(dx,dz)-1 strict interior lattice points: any collinear
integer point advances by an integer multiple of the primitive displacement.

A→B and T→B have gcd 1, so neither can take an exact new packed projected
vertex between its existing endpoints. A→T has gcd 2, but its one strict
interior point is at x=-83.365013122559, outside the guard-passing local
collar x[-80.95,-80.625]. No strict original edge intersection in that
collar is representable as a new exact binary32 pin. A narrow OGR clip
there followed by independent rounding cannot create a genuinely
shared packed edge. This is not an impossibility theorem for a redesigned
larger collar; use existing pins and verify all original support and
boundary observations as separate gates.

```sh
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_lower_gap_lattice.py |
  cmp - docs/breakwater-docks/qa/n04-va-y04-s81-lower-gap-lattice.json
```
