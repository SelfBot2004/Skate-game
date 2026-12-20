# K7 follow-up: separately capped footway interiors

New opt-in previews inherit their earlier K7 closed scenes. These are
surveyed held interiors, not continuous footways or routes opened for skating.

| Survey | Tested survey station intervals (m) | New closed footway | Native checks |
|---|---|---:|---:|
| K7-02 | 28.1761–36.4261; 40.3483–45.0983; 48.4105–59.9105; 63.9105–71.6605; 76.4105–91.6605; 127.4988–143.4988; 147.7488–159.9988 | 75.75 m | 8,100 |
| K7-03 | 10.7500–28.2500; 31.5000–46.5000; 90.7500–115.5000; 180.8499–206.8499 | 83.25 m | 8,451 |

The 11 pieces are 3.50 m clear. The [selected footprint screen](k7-followup-selected-plan.json)
checked 2,591 protected plan and prior native shapes. It keeps 1.25 m beyond
each end, 0.25 m beyond each side and 0.40 m guard clearance. Full-cap
previews remain independent. No changes to the default playable map.

Godot 4.8.stable.official.6b1d9928d at fixed 60 Hz passed 16,551 total checks:
10,176 deck and kerb rays, 616 physical cap rays and 44 capsule sweeps.
Maximum elevation residual 0.005762 mm. Every scene kept all 80 original road caps,
120 old carriageway rays, 161 retained gatehouse and footway cap rays,
30 prior P75 panel rays and 12 P75 court rays.

Closed footway credit: 159.00 m. No asphalt added or crossing opened; no
stock-rider, visual or Android approval.

- [K7-02 native result](k702-followup-native.json)
- [K7-03 native result](k703-followup-native.json)

Replay:

```sh
SURVEY_CAPPED_SCENE=K702FollowupClosedQA godot --headless --path . \
  --disable-render-loop --fixed-fps 60 -s tests/survey_capped_walk_gate.gd
SURVEY_CAPPED_SCENE=K703FollowupClosedQA godot --headless --path . \
  --disable-render-loop --fixed-fps 60 -s tests/survey_capped_walk_gate.gd
```
