# N04 s81: bounded feather regrade on measured rim anchors

Of the 21 pairs between seven actual native rim samples, only the final
pair makes an exact pinned edge impossible below the unchanged 5.3%
limit. It needs either 0.762 mm more horizontal run with heights held,
or a minimum symmetric 0.0202 mm height change at each endpoint. A
test adjustment of about 0.0275 mm at those two endpoints gives a
5.0% maximum between these seven anchors; the other five are unchanged.

This is a necessary finite constraint check, **not** an acceptable
collision surface. It does not license a height discontinuity at the
old boundary or fix the previously measured transverse 6.710% fan.
The next geometry gate must move the transition perimeter outside
the corrected feather points, pin it to new exact native witnesses,
and replace the affected feather once rather than overlaying it. Replay
all 72 perimeter pairs, check every triangle's full 2D gradient, keep
the 0.35 mm seam criterion and preserve the existing walk, locked gate
and original stops. No surface or barrier changed; no length credited.

Re-run:

```sh
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_height_envelope.py \
 | cmp - docs/breakwater-docks/qa/n04-va-y04-s81-height-envelope.json
```
