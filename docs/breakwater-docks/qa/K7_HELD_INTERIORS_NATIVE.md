# K7-02 and K7-03: six newly verified held interiors

Six separate survey interiors now have native walking surfaces and
physical end barriers. These opt-in builds inherit the prior W3-10
or K3-18 preview and the original P75 and road closures. Neither
is added to the playable scene. The plan calls these skate corridors;
the new evidence is for capped footway geometry only, not
continuous skating routes or a public crossing.

| Survey | Tested station intervals (m) | New closed footway | Full checks |
|---|---|---:|---:|
| K7-02 | 94.4383–124.9383; 227.6130–255.1130; 257.6130–280.1130 | 80.50 m | 7,851 |
| K7-03 | 60.75–88.25; 120.8166–148.3166; 150.8333–178.3333 | 82.50 m | 7,995 |

Both use 3.50 m of clear width. The [plan screen](k7-held-interiors-selected-plan.json)
uses 1.25 m of end allowance, 0.25 m beyond each side and at least
0.40 m keepout distance. The two clean native hosts verified
10,432 deck and kerb rays, 336 physical barrier rays and 24
capsule sweeps. Maximum deck-height residual was 0.011370 mm.
Each preserved all 80 original road barrier footprints, 120 old
roadway rays, 101 original gatehouse/prior footway stop rays,
30 P75 physical barrier rays and 12 court floor rays. The original
approach and side comparisons also passed (1,874 and 1,890).

Credit is 163.00 m only in the closed-footway ledger. No asphalt
centreline was added, no crossing opened, and nothing here establishes
visual, stock-rider or Android approval.

[K7-02 native gate](k702-survey-interiors-native.json).
[K7-03 native gate](k703-survey-interiors-native.json).

```sh
for scene in K702SurveyClosedQA K703SurveyClosedQA; do
 SURVEY_CAPPED_SCENE="$scene" godot --headless --path . \
  --disable-render-loop --fixed-fps 60 -s tests/survey_capped_walk_gate.gd
done
```
