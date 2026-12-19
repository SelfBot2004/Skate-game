# N08 D-N08-02 native inlet: trial rejected

[Raw A/B evidence](n08-drain-native-rejection.json). At the fixed drain
anchor (s45.004, 250 mm inside the east asphalt edge) I tested two
triangulations of the grade-only drain proposal. Both used a flush
0.30 m × 0.20 m grating shaded on the same native carriageway collision
surface, with the two original outer caps exactly preserved.

The fine 50 mm mesh delivered the intended 12.000 mm local grade. It
passed all 26,897 standard join checks and the 773-footprint audit,
retaining 640 inherited collision shapes (0.700 m lamp clearance and
1.514 m PC49 clearance). Both the original and fine variants completed
all 12 targeted stock traversals and missed none of the live four-wheel
rays. But the fine geometry introduced 84 grounded-state flags where
the stock join had zero, and two dense patch probes did not report
the expected support.

The coarser alternative still introduced 56 flags, reduced the
12 mm centre depression to 10.513 mm and had two vertical probe misses
at the upstream boundary (s43.754 at offsets −3.45 and −3.40 m).
Although wheel rays continued to find pavement, these results cannot
pass the rider/shape gate. The next geometry-only experiment should
stitch equal vertices at the patch boundaries rather than ending the
inset subdivisions against an unsplit carriageway edge, and establish a
floor-contact regression against the flat control before adding an
inlet to the join. Do not tune the stock rider globally.

Neither candidate is merged into the road or tested on Android. The
existing N08 join, outer caps, east-footway status and staging ledger
are unchanged. No simulated fluid-flow claim.
