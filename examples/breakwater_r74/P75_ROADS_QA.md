# P75 staff court and two held N02 approaches
Open `review/BreakwaterP75RoadReview.tscn` in Godot 4.8 and choose P75 Roads or
P75 Court. The two new review stops are staged, not a game menu or playable
release. The default game and the previous closed review remain unchanged.

- N02 s220–239 west and s263–280 east provide 36 metres of crowned 7.3 m
  asphalt carriageway, kerbs and both 1.8 m footways. The east hard edge
  was moved after the first tie-in intersected P75. The final east
  formation is 0.149 m clear. J05 was not built or connected.
- P75's exact rotated 15.2 × 13.0 m formation is cut into the one existing
  terrain owner on the original grades: separate paved court and 2 m rear
  walking strip. Four ordinary bays and the wider proposed bay/transfer
  marking follow the original local dimensions and are separate from the
  stripe-free protected strip. No accessibility/swept-path approval.
- New original placement: four road closure screens, driveway closure and
  its staff identification plaque, four precast ordinary-bay wheel stops,
  and four shader-only repairs on the road. No parked cars, no road access
  across J05, no P75-D or P75-W connection, and no active traffic.

## Verification
- Independent 38,871 native checks, 492 unchanged prior nonmacro collision
  fingerprints, 13,768 unchanged outside samples. Road owner's 5,674 tests
  also passed on the corrected sections. Independent OGR verifies
  zero overlap between new approach floors or into P75.
- P75 court 12,696 native assertions, 3,172 floor rays retaining source grade
  (0.00215 mm sampled maximum), and 23 driveway closure rays. The floor
  checks peel only the named driveway hold and four wheel stops; ordinary
  closure, wheel-stop and rear-clearance tests retain full collision masks.
- Four road screens passed 467 native checks and 104 capsule stops.
  Actual riders completed all 96 physical runs including 24 deliberate cap
  stops, but only 77 passed strict uninterrupted contact. The 19 failures
  remain recorded; neither section is open and no controller change is
  included. Android performance was not measured.
- Older N02: 45/48 complete stock ride records match exactly. The other three
  differ only at their final barrier poses, up to about 0.106 mm vertically;
  there are no new failures and all ten older cap rays still hit.
- Offline views use native Godot geometry with represented materials;
  no GPU render or in-game screenshot is implied.
