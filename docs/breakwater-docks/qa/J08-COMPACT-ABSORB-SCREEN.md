# J08: Compact N03 single-owner feather screen (held)

Do not add an independently feathered strip at s394.25. A continuous
same-owner cut would leave the existing hard geometry and cap at s394.09
unchanged, remove the old s394.25–395.50 feather, continue the exact +2 m
compact axis to s398.25, and place a single terminal feather through
s399.50. This fits four metres of hard length with 0.439 m to the
surveyed hold. It is not an approved span.

OGR finds all 10.473313 m² of old feather covered by the replacement,
with zero plan overlap into the retained upstream slice. The 33.519689 m²
of new footprint is all on land and is 4.440121 m from the J08 reserve
and 6.131177 m from lamp L-N03-14. However, it overlaps the unbuilt N12
reserved corridor by 1.263128 m². This is distinct from the already-built
N12 east approach: the new footprint is still 5.331570 m clear of that
approach's conservative symmetric formation bound over s45–64.25.

Short quintic alignment shifts do not provide an independent alternative:
+0.75 m still overlaps N12, +1.00 m clears by only 48.401 mm (below the
0.40 m planning guard) and vacates 0.013580 m² of existing feather,
while +1.25 m and +1.50 m self-intersect. Negative shifts worsened the
reserved overlap. Keep the survey and caps fixed. Carry the unshifted
same-owner continuation into a shared N03/N12 design with a graded
surface and no overlapping future cuts; do not approve it separately.
Prove exact retained upstream triangles and panel, single-owner old
feather removal/replacement, restored macro rim, and native full-host
floor, closure, pedestrian and swept clearances.

This is a 25 mm OGR sampling screen, not generated or mounted geometry.
The reported centre heights are the survey profile, not the native
terminal feather's macro blend. No release or mileage.

Reproduce:
`/usr/bin/python3 tools/breakwater_qa/j08_compact_absorb_screen.py`

## Shared-ownership partition

The [OGR partition](j08-shared-ownership.json) splits the same 33.519689 m²
added formation into 32.256561 m² exclusive N03 and 1.263128 m² shared with the
future N12 reservation. All of the shared zone lies outside the proposed N03
hard asphalt. The partition covers the original expansion exactly, with zero
duplicated area, and lies 5.331570 m from the conservative existing N12 cut.
No other checked reserve lies within 0.40 m.

Keep the original N03 barrier at s394.09. Assign the 1.263128 m² feather to
one common terrain owner; an N12 follow-up must clip to that owner instead
of laying a second feather over it. Mesh, equal levels at the ownership
edge, and native collision are unverified. This does not open the route or
add mileage.

`/usr/bin/python3 tools/breakwater_qa/j08_shared_ownership.py`
