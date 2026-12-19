# J08 shared merge: held design screen

Keep the published road ends, crossings and traffic closed. This is an
OGR plan plus surveyed-grade study, not a mesh or mileage. The proposed
shared road surface needs native collision, stop, old-floor, pedestrian
and swept-path tests before any release decision.

## Why the surveyed ribbons should not be built independently

J08 is a shallow merge before the basin T, not three independent slabs.
N12's surveyed bearing at the node is around 11°, N03's around 1°.
The compact N12/N03 support envelopes overlap about 95.3 m². N12's
reserved independent formation overlaps the fixed L-N03-14 reserve
by 1.103 m²; the unmodified 6 m asphalt also conflicts with its reserve.
Taking a union of these unchanged ribbons does not fix the conflict.
Relocating the light would still leave a duplicate road owner and the
outer N04 walk problem. No request or permission to move either lamp
is inferred.

## Candidate: keep both lamps, merge N12 earlier

- Keep the full 7.3 m N03 trunk and 7 m N04 entry and one connected
  paved polygon. Blend N12's full 6 m approach into the N03 corridor
  over N12 s65.5–81, then use N03's owner, not a parallel collider.
- The first plan option that clears protects both fixed lamp footprints:
  clear carriageway is 1.853 m from L-N03-14 and 1.851 m from L-N04-06.
  Preserve the lamp foundations and their existing ground elevations.
- Three 1.80 m clear pedestrian sketches fit. Keep the N03 north walk
  continuous, bring the freight-side outer walk into N04 west without
  crossing traffic, and route N04 east around its own lamp to N03 east.
  The direct N04 east walk fails; the proposed bypass clears its lamp
  reserve by 0.689 m. The bypass starts below the held approach, near
  N04 s161.5, so the native tie must preserve the existing s165 road
  and confirm the live pedestrian connection. These lines do not add
  or reopen an N04 crossing.
- Match the N03 priority crown over one shared boundary. The draft
  N04 blended grade preserves the s173 pin and matches the same
  N03 target at the terminal on five cross-section strips; maximum
  draft local longitudinal grade is 2.406%. Ground treatment outside
  these strips, drainage, corner radii and freight swept motion are not
  approved by this test.

## Next safe construction task

Compare the 2 m offset at the existing west N03 compact terminal to
this surveyed-axis design; verify exact height and both terminal
caps before adding any transition. Pin all outside caps and every
protected floor; build a constrained single-owner grade and side
slopes; prove 1.80 m usable width through the real bends. Keep any
new footprint closed until bounds, clearance, native floor and
physical stop checks are complete. Do not add ledger credit from this
screen.

    /usr/bin/python3 tools/breakwater_qa/j08_shared_merge_plan.py --geojson /tmp/j08-planning.geojson
    PYTHONPATH=tools/breakwater_qa /usr/bin/python3 -m unittest tools/breakwater_qa/test_j08_shared_merge_plan.py
