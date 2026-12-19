# N05 welfare bounded road trial

Open `BreakwaterN05WelfareBoundedQA.tscn` explicitly. This fixture adds
one independently capped candidate length: s160.75–166.25. It preserves
the surveyed 5.50 m asphalt pavement, with compact kerb/apron edges,
a 0.75 m cross-axis correction and the normal
1.25 m feather allowance. These edges are not new footways.

The old direct s139–148 join remains rejected: its macro terrain
introduced an extra floor sample at (-182, -38) in the protected W6-B03
footpath. This alternate proposal does not replace any old road,
remove any holds, or attempt to open or connect either crossing. The
check compares a 21×21 witness grid that includes that point, with
unchanged older carriageways and all regular protected sample classes.

From the repository root:

```sh
godot --headless --path . --script res://tests/n05_welfare_bounded_polygon_export.gd > /tmp/n05-cuts.log
/usr/bin/python3 tools/breakwater_qa/n05_welfare_bounded_plan.py --godot-log /tmp/n05-cuts.log
godot --headless --path . --script res://tests/n05_welfare_bounded_gate.gd
godot --headless --path . --script res://tests/breakwater_r74_road_batch_holds_gate.gd -- res://examples/breakwater_r74/n05_welfare_bounded/BreakwaterN05WelfareBoundedQA.tscn
```

The standard stock approach requires at least 8 m per candidate, so
this short capped length is not a successful stock ride or a ready
through-route. The default game and release build are not changed.

**Closed native QA only.** The unseated comparator reproduced one exact
inherited collider warning, traced to a 1.19e-8 tilt-component difference
on `Pass2WesternFreight/Y02GoodsBox2`. A/A controls were exact; the
12 local macro triangles and 20 nearby cut bins were unchanged A/B.
After the fixture-specific stable seat below was verified in real
physics, all 14,823 strict checks passed, including all 1,317 byte-exact
inherited collider records. The native 5.50 m remains closed and is not
part of any linked or default playable route.

The QA-only `N05Y02AuthoredSeat` trials an explicit reproducible seating
orientation for that one named static box. It does not move its origin
or alter collision dimensions. The orientation was captured from
bit-identical repeated loads of the original unmodified N06 scene. The
seat refuses a different box origin/dimensions or an invalid live floor
support and is then compared with the normal exact native shape digest.
No other fixture, global implementation or default placement is changed.
