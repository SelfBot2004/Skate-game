# N04 / VA-Y04: s81 return edge, mounted-source rejection

This is the next piece after the bounded macro-only trial. The 1.80 m
strip follows the reviewed ramp 1 from shared row 12 to existing s81
portal row 29, **4.882136 m** along the centre. The tested source is the
unchanged actual `BreakwaterR74N04Y05JoinTrialQA` scene. No replacement
shader, collision, default scene, APK, opening or route credit is involved.

The proposed central strip has zero positive-area hard floor cut:
3.577971618 m² lies over live macro, 1.008199271 m² over the Arm3 west
feather, and 4.198147114 m² over Arm3 west footway. Its original s81
portal edge is already a height match within 0.00002 mm. Preserve those
width and height controls, including the kerb at the portal endpoint.

It is not safe to join by applying the earlier macro-only 120 mm rim.
The same rim method would touch 0.070264461 m² of retained Arm3 kerb, and
some side-4 triangles exceed 32% grade by rows 15–16. A separate
12-width search (25–600 mm, maximum 130 mm change per row) used native
triangle heights and exact hard-floor intersections, with a 5.3% local
grade limit. No complete feasible side: side 4 first stops at rows
14–15, while side 0 first stops at 24–25. This bounds the search; it is
not a claim that every possible topology fails.

Next construction needs explicit local polygons at those row pairs:
split the new floor at the original macro/west feather/west footway
owner edges, move the blend into the replaceable west verge instead of
making a normal-offset apron, and anchor the terminal seam to the
retained original walk/kerb heights. Keep the hard floor, locked gate
and all six physical holds. Prove no overlay, gap or duplicate floor
with mounted rays and shape hashes before using it as a tie.

The single native witness run passed 247 checks (220 perimeter samples,
10 locked-gate and 12 held-panel hits). Reproduce the complementary
edge screen from its disposable native export; do not commit that
larger machine dump:

```sh
N04_VA_MOUNTED_EXPORT=/tmp/n04-s81-source.json \
  godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/n04_va_y04_mounted_cut_witness.gd
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_portal_edge_screen.py \
  /tmp/n04-s81-source.json --verify
```
