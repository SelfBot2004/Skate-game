# R401/R402 held industrial approaches

This batch contributes **85.50 m of proposed new hard road** in six uniquely named road strips, not 85.50 m of through-road. Source: published R7.1 survey and R7.2 junction/crossing/marking register, with R7.4 retained access/stunt footprints. All rows use surveyed carriageway widths and at least one full footway. A shorter edge on the other side is a maintenance margin, not a second walk.

| Street | Hard chainage m | Length m | Footway |
|---|---:|---:|---|
| R401 South | 13.25–38.75 | 25.50 | Both |
| R401 South mid | 60.00–70.50 | 10.50 | Left |
| R401 J22 approach | 89.25–98.75 | 9.50 | Left |
| R401 beyond J23 | 255.75–268.25 | 12.50 | Left |
| R401 beyond J24 | 394.00–408.00 | 14.00 | Left |
| R402 mid | 19.25–32.75 | 13.50 | Left |

The 1.25 m formation transitions and conservative asymmetric end hardware envelopes are included. R401's previously staged four formations are not counted. Actual curved footprints matter: R401 J24 north end at s408.75 would clear the next old formed road by only 0.22723 m; s408.25 would clear by only 0.36104 m. This batch cuts off at s408.00 to retain 0.43356 m versus the existing 0.40 m gate. The proposed J23-north formation clears old s271.25–318.75 by 0.49989 m.

The **J22 link remains held**: its two new approach strips stop outside the existing 8 m exclusion. Shared pavement and profile, W401/W404 footway protection, and checked service-vehicle turning all remain distinct work. J01, J10, J23–J25 and the affected crossing buffers remain untouched. Neither the proposed road lengths nor the independent footprint prove gameplay, native wheel contact or Android performance.

The bounds check includes 883 protected site/plan shapes including the Pass4 arrival placement envelopes, Marine Repair bounds, H01 trial footprint, retained Y41 host parcel and conservatively padded B26 pads. Closest Pass4 witness is Y41 at 45.78530 m.

```sh
/usr/bin/python3 tools/breakwater_qa/industrial_batch_footprint.py --verify
PYTHONPATH=tools/breakwater_qa /usr/bin/python3 -m unittest test_industrial_batch_footprint
```
