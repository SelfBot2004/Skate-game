# W402 single-owner lower approach candidate

This distinct plan candidate keeps the exact surveyed 2.5 m clear deck,
125 mm kerb and unchanged 0.40 m clearance gate. It replaces the existing
south end blend only, rather than adding an overlapping independent leaf.
Formation begins at s6.75 with west offset 1.375 m to s7.50, then restores
the 250 mm side tie by s7.875. The east offset stays at 1.50 m. A 1 m
longitudinal blend ends at s7.75. Proposed new hard work ends at s10.00:
2.25 m ahead of the old s10.00–20.75 hard surface. Final overlap with
the existing cut-and-cap envelope is 2.99999 m², wholly on its old blend
side; there is no area overlap in the retained hard station interval.

Across 1128 other guards, the proposed shape is 0.431047 m from the
nearest exact old road cut and 0.438798 m from the nearest exact road
cap. With both full side ties, the same footprint fails at 0.306853 m.
Starting the reduced tie at s5.5 also fails at 0.338721 m, so fitting a
wider or much longer piece here requires a genuinely different alignment
or grade scope. Neither alternative was built.

For a future isolated mount, modify only the old W402LowerFootway
beginning on one owner. Preserve the old s10 hard-edge vertices and
all later hard faces verbatim; tessellate the asymmetric extension on
the real macro grid, clip the original s9–10 blend only, and use one
physical owner at the s10 seam. Approve any active transition only
after exact prior deck, road and stop regressions and a full swept
replacement outside stop: do not silently remove the old inner cap.
At the narrow-side intervals the original kerb ends at macro height;
prove this interface with native seam and support rays. The screen
does not mount geometry, certify that slope or motion, or credit metres.

```sh
/usr/bin/python3 tools/breakwater_qa/w402_coordinated_join_screen.py |
  cmp - docs/breakwater-docks/qa/w402-coordinated-join-screen.json
/usr/bin/python3 tools/breakwater_qa/w402_lower_extension_screen.py |
  cmp - docs/breakwater-docks/qa/w402-lower-extension-screen.json
```
