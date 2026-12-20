# E03: same-pose queries separate numerical travel from lost floor

Using the same synthetic grade fixture as [the translation A/B](E03_WORLD_TRANSLATION_AB.md),
the stock rider moves only against the translated static body on physics
layer 1. A baked-vertex copy of the same world triangles is on layer 2.
A separate non-colliding kinematic query body uses the stock capsule's
local shape transform and margin. It captures results against each layer
at the same pre-step pose, ignoring the actual rider in both queries.
Neither floor flags nor movement settings are edited.

The 271 grade-only snapshots had no floor flags and 40 different
downward query signatures. The 232 grade-plus-crown snapshots include
all 39 stock loss ticks (27 and 12 at 2.17 and 4.15 m/s), matching the
earlier negative-X arm. At every snapshot both encodings provide a
downward hit and endpoint recovery hit, and neither reports a hit on
the forward capsule query using the pre-step velocity. Complete
downward signatures differ on 188 grade-plus-crown snapshots, including
29 losses; the largest vertical travel difference on a flagged tick
is 691.406 µm. The query's forward motion is a velocity proxy, not the
stock solver's exact requested motion for that tick.

The shape representation changes returned distance/normal without
changing the presence of capsule support. That difference also occurs
on healthy frames; it is not a correction criterion. This rules out
choosing a fix based solely on a hit/no-hit result in this small fixture.
Keep fixed timing, stock controls and scene settings unchanged.

```sh
E03_MATCHED_QUERY=1 E03_AB_TRANSLATION=negative_x godot --headless --path . \
  --disable-render-loop --fixed-fps 60 -s tests/diagnostics/e03_synthetic_support_ab.gd \
  >/tmp/e03-matched-query.log
/usr/bin/python3 tools/breakwater_qa/e03_matched_query.py /tmp/e03-matched-query.log
```

See [query breakdown](e03-matched-query.json). This is not a real dockyard
traverse, Android performance test or controller fix.
