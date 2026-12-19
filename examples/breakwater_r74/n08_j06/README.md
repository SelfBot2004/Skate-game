# N08 isolated approach toward J06

This opt-in fixture extends the existing **southern** N08 continuous
54.50 m proof (s17.75–72.25) to **58.50 m**, s13.75–72.25. The new
interval is exactly **s13.75–17.75**, 4.00 m. The separate northern
64.50 m trial towards PC49/PC24 is untouched. Do not count this scene
and the 54.50 m alternative together.

The full 7.0 m surveyed asphalt/grade stays on the existing axis. The
short new positive-u (west) edge is a 0.18 m maintenance apron, not a
new walkway link; a smooth taper restores the original full-width west
footway at s17.75. The temporary eastern apron at the original lamp
pinch, existing two-quad road triangulation treatment, northwards
end s72.25, and distal barrier datum/width are retained. No lamp is
moved. This alternate builds one new lower physical closure and
retains the original distal closure geometry.

J06, J15 and PC15 remain one coupled held dependency. The new
formation begins at s12.50, still outside the mapped s0–12.429
register hold; independent checks measure its spatial clearance from
the full 8 m J06/J15 reservations, PC15 crossing ribbon and exact
cap polygons. The unmodified full-width footprint would collide with
L-N08-01, which is why only the apron width is adjusted on this
isolated approach. The full J09 post-PC24 opening is not attempted:
the remaining marked strip has only 0.529 m after both formation
allowances, before checking any adjacent clearances.

Native regression passed 6,210 checks: 1,925 exact road supports, 640
unchanged prior collision shapes, and 396 protected floor columns. Two
Y08 hardstand columns already had two coplanar owners before this change.
Both exact owner sets and levels are retained (highest measured protected
drift 0.001431 mm); their first-ray ordering can swap, and the evidence
retains both exact witness pairs. No Android, public access, crossing or
junction approval is inferred.
Stock rider passed 3/4 strictly: both coasts and both exact stops had no wheel miss. The one floor-state flag was on the first lower hold contact (tick 108), with the same pavement still found at 0.8673 mm of capsule travel. It is not waived.

```sh
N08_J06_FOOTPRINT=/tmp/n08-j06-footprint.json godot --headless \
  --disable-render-loop --fixed-fps 60 --path . -s tests/n08_j06_held_approach.gd
/usr/bin/python3 tools/breakwater_qa/n08_j06_held_approach.py --native /tmp/n08-j06-footprint.json
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_road_batch_holds_gate.gd -- \
  res://examples/breakwater_r74/n08_j06/N08J06HeldApproachQA.tscn
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_road_batch_stock.gd -- \
  res://examples/breakwater_r74/n08_j06/N08J06HeldApproachQA.tscn N08J06
```
