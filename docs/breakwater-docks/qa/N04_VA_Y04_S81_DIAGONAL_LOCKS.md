# N04 s81 diagonal edge and isolated old void

A lower-z edge from the fixed walk at (-79.706422, 220.60) to the
macro return (-80.65, 220.03) stays outside the captured cap interiors.
Across its original piecewise native planes, the slope along the edge
peaks at 5.196014%, with a maximum source-plane endpoint jump of
0.000074 mm. Two screened lower-z candidates meet the directional
5.3% limit. This is a viable *boundary candidate*, not a 2D surface:
the native planes crossed are steeper in other directions and the
interior needs an independently triangulated grade. The 121 supported
straight upper-z candidates failed; best direction still 14.989783%.
A wider upper-z source capture or a different path around the steep
native feather is needed. No cap or route should change meanwhile.

Separately, a compact Godot 4.8 test on exact captured source triangles
confirmed the named float32 witness really has no old hit, and the
82-triangle draft hits at that point from a single collision owner with
0.000100 mm height error. The two adjacent old owner controls still find
macro and feather in the original mask; an exterior macro point and the
protected hard-walk control do not hit the draft. The two assemblies use
separate query masks: this verifies the void probe only, not a one-owner
actual weld or full collision approval.

```sh
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_diagonal_locks.py |
  cmp - docs/breakwater-docks/qa/n04-va-y04-s81-diagonal-locks.json
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/n04_s81_void_compact.gd
```
