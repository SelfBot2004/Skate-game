# W3-10 and K3-18: four new independently held footways

All four surveyed straight interiors passed in separate, unchanged
inherited Breakwater Godot hosts. Neither test scene is referenced by
the default build. Each leaf is capped at both ends, so this is
closed-preview footway coverage, not road metre credit or route access.

| Survey | New tested chainage (m) | New metres | Clear width | Full native checks |
|---|---|---:|---:|---:|
| W3-10 | 50.6066–59.3566 and 91.2451–101.7451 | 19.25 | 2.5 m | 3,152 |
| K3-18 | 6.8079–15.3079 and 17.9128–32.9128 | 23.50 | 3.5 m | 3,458 |

The GDAL [footway sweep](HELD_FOOTWAY_CANDIDATE_SWEEP.md) screened
each selected deck with a 0.25 m side allowance and 1.25 m end
allowance. The W3-10 portions remain clear of the E05 construction
formation and RT25 access respectively; the earlier untrimmed RT25
proposal was not used. The two K3-18 leaves here are the surveyed
northern alternatives, not the three additionally screened (but
untested) leaves closer to E05.

The two full tests cover 2,736 deck/kerb rays, 224 physical cap rays
and sixteen short stopped capsule sweeps. Both retain 80 original
road barrier footprints, 120 older roadway rays, 61 gatehouse and
existing footway cap rays, 30 physical P75 barrier rays and 12
court floor rays. In the two separate hosts the old approach/side
floor checks number 1,238 and 1,272. Largest deck height residual
was 0.029134 mm. No stock-rider, appearance or phone test is implied.

[W3-10 native report](w310-survey-interiors-native.json).
[K3-18 native report](k318-survey-interiors-native.json).

```sh
for scene in W310SurveyClosedQA K318SurveyClosedQA; do
 SURVEY_CAPPED_SCENE="$scene" godot --headless --path . \
  --disable-render-loop --fixed-fps 60 -s tests/survey_capped_walk_gate.gd
done
```
