# J08 exact original crease pin screen

Source f6916f40c87a34c3542093d4dceca721919bc0f2, using the held
right-anchor candidate from 794ee402 as input. Offline exact rational
edge/plane arithmetic and lossless WKB constrained triangulation;
no engine mount or unchanged visibility/physics claim.

Fourteen true old-source creases cross the derived cutter at
non-dyadic interior edge points. Three terminal edge intersections
have native float32 XZ hinge sites within 34 micrometres when both
bracketing choices are tested. The other 11 nearest XZ sites are
9.438 mm to .790 m away. None of the close terminal brackets has
exactly representable common height. Their exact XYZ lattice has
nearest distinct anchors .175924 m, .220545 m and .013520 m away.

The inward XZ bracket combination retains the literal caps/roads
(outside output scope), adds no area, covers all hard asphalt
footprint, admits no new reserve area, and does not cut any of
the existing 98 probe locations or eight coupons. It fails exact
projected ownership after per-face float32 repacking: 6.224804e-6 m²
hole, 9.719126e-6 m² cutter overlap, 10 triangles reaching outside
their original source plane's projected domain. Pair overlap is 0.

The inward exact-XYZ layout also keeps all hard asphalt, probes,
and coupon footprints. It still gives 8.516090e-6 m² hole,
3.405341e-6 m² cutter overlap and 10 crossings. A third route
returned whole native source clusters to the old macro owner.
The most promising additional hinge at (-85,322.9691162109375)
with the inward-XYZ terminal removes all cross-plane triangles
and cutter/pair/excess overlap, but leaves 4.713889e-6 m² gaps and
returns .861293112 m² of hard asphalt to the old terrain. It is
not accepted. No stage may flatten or shrink that roadway to
hide the mismatch.

Run `/usr/bin/python3 -B tools/breakwater_qa/j08_crease_pins.py
docs/breakwater-docks/qa`. Exit zero only prints diagnostic
evidence; the geometry stays held. Keep the right-anchor projected
baseline and original collider/caps untouched pending a different
design preserving both exact gates.
