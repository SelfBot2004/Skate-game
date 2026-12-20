# B03 conforming seam lattice screen

This is an OGR/binary32 screen, not a mounted fix. The unchanged named
witness in face 4411 is 7.001 mm outside the projected apron at Godot's
representable ray coordinates. Its nearest apron segment permits two
intermediate binary32 grid points. The narrower face 4416 witness is
only 1.268077 µm outside, and the nearest straight segment has **zero**
intermediate binary32 points. That follows from the lattice GCD in the
local X/Z exponents, not a tolerance comparison. Whole original-face
retention would put 0.050511 and 0.955110 m² respectively back inside
the apron. This rules out both inserting an independent exact Steiner
vertex on the narrow existing edge and restoring the whole old face.

A small common-edge redesign is possible on paper: add the shared
binary32 node (-195.0277099609375, -36.39659118652344) to both the apron
and original-ground cut. The triangular notch lies wholly within the
old apron footprint; it gives the named ray 7.837 µm clearance, transfers
0.000000100408 m² to original ground in plan, and yields one and 22
intermediate binary32 points on the two resulting segments. The
7.629 µm search target used here is only a design screen, not a change
to any Godot pass/fail threshold.

Next author both sides from that same edge, retaining original face
heights and verifying every exterior/native signature and prior
interior witness; the 4411 height/normal mismatch remains independent.
Do not use a notch on only one owner (it would leave an uncovered
sliver or double support). Do not add the apron or count any road
length based on this evidence.

```sh
q=docs/breakwater-docks/qa
/usr/bin/python3 -B "$q/plan_n05_b03_curved_apron.py" >/tmp/b03-plan.json
/usr/bin/python3 -B "$q/n05_b03_conforming_lattice_audit.py" /tmp/b03-plan.json \
  "$q/n05-b03-full-source-export.json" "$q/n05-b03-full-source-replay-native.json"
```

[Exact OGR results](n05-b03-conforming-lattice-audit.json)
