# N04 s81: a lower-gradient lateral corridor

The stored native faces support a continuous straight macro return at x=-80.55
from z=220.90 through 222.65. The draft connects 36 original footway edge and
macro return point pairs, at 50 mm spacing. The resulting 70 draft triangles
peak at 4.490247% in two dimensions, leaving 0.81 percentage points below the
5.3% gate. A narrower x=-80.45 alternative peaks at 5.153639%. Neither touches
the interior of the hard walk intentionally, but coarse edge chord rounding
still produces 7.21e-9 m² hard overlap in OGR. An existing 3.101815e-6 m² source
sliver has no native owner. Neither has been accepted or installed.

Use the wider return as a candidate design, not a finished join. Next insert
the exact hard-face edge breakpoints and resolve the measured source sliver
before building a mesh. Capture beyond both ends so the north and south
returns can lock back onto the old grade without crossing the steep feather.
Retain the actual gate and panel controls. No route, collision, source scene
or mileage changed.

```sh
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_lateral_corridor.py |
  cmp - docs/breakwater-docks/qa/n04-va-y04-s81-lateral-corridor.json
```
