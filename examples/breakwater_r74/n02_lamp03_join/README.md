# N02 lamp-03 capped connection

This single-owner preview fills **2.75 m** of surveyed 7.30 m asphalt
at s72.25–75.00. It joins the existing 19.75–72.25 and 75.00–136.00
hard surfaces for a 116.25 m capped preview. It does not co-mount
the separate early or Lamp12 joins.

The positive verge narrows through the fixed L-N02-03 reservation and
returns to the original extent by s78.75. The negative verge grows
from the incoming maintenance shoulder into the existing full section
by s75.00. The carriageway and kerb widths remain fixed. Neither the
lamp nor building/stunt/access reservations are shifted. This does
not establish a continuous full-width walk on both sides.

The original outsides are retained at s19.75 and s136; the four
PC12/PC37 approach panels remain physical closures. No held crossings
or junctions open, and no playable or Android build changes.

```sh
N02_LAMP03_EXACT=/tmp/n02-lamp03-exact.json \
  godot --headless --disable-render-loop --fixed-fps 60 --script tests/n02_lamp03_join_gate.gd
/usr/bin/python3 tools/breakwater_qa/n02_lamp03_join_footprint.py /tmp/n02-lamp03-exact.json
```
