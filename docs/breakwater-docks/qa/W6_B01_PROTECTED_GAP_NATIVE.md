# W6-B01 gatehouse: 3 m floor infill with every closure retained

The 3.00 m gap between the two verified staff approaches now has a
2.00 m-wide floor in the separate `W6B01GatehouseTeeClosedQA` scene.
The 8.25 m and 8.00 m original leaves plus the new gap form 19.25 m
of floor geometry. No portion of the reserved W6-P01 branch was
built. The two inside panels and both outside panels remain in place;
the original B01 door remains closed.

The [full native gate](w6-b01-protected-gap-native.json) passed all
652 checks on Godot 4.8 at fixed 60 Hz. Both old decks matched the
18 literal top-ring vertices. The test recorded 192 new floor and kerb
rays, 192 unchanged original macro hits under the new deck, 28
two-sided seam probes, 40 exact old panel hits, 70 preserved old
floor hits, all 80 original road caps and the unchanged first hit on
the original closed door. The new floor comparison error was at most
0.000318 mm. Only the new infill was mounted.

This is 3.00 m of closed footway credit, not a through route. Existing
vertical foundations, old barrier fixtures, B01 door, and regular
playable scenes are unchanged. Any later off-panel traversal test
must certify its alternate outside closure and original seam safety
before temporarily changing any inside barrier in an isolated host.

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 \
 -s tests/w6_b01_held_tee_gate.gd
```
