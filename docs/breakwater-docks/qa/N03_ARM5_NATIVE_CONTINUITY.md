# N03 Arm 5: native forward-support witness

Exact source: 568e9da93f668d0436a3d032568399a232c13f95. Pinned Godot
4.8.stable.official.6b1d9928d, fixed 60 Hz and physics/tolerances unchanged.
The full stock marker SHA-256 matched the prior receipt byte-for-byte:
9c6598dc48d1891cc454048c5c16af3627eae29bafb02e44e68037d321060af7. Stock remains 22/48
strict with 111 floor flags, 30/30 physical stops and 10/10 terminal rays.

- 105 previously grounded non-wall flags before guard contact
  had the same asphalt underneath. 105 requested upward
  world motion, with prior-normal request from -2.7e-08 to 1.9e-08 m/s.
  The existing capsule sweep found the same asphalt in
  105/105
  with 0.84375–0.99609 mm of sweep travel.
  105 were before the new s496 reach;
  0 were within it.
- For 102 nearby matched positive-up comparisons, residuals
  overlapped across the three lateral strips: after three requested steps,
  losses -0.10845 to +0.08820 mm versus healthy -0.08989 to +0.09334 mm; at 0.30 m, losses
  -0.13573 to +0.11051 mm versus healthy -0.11698 to +0.11780 mm. The 1/2/3-step and fixed
  0.05/0.10/0.20/0.30 m settings were measured separately.
  A negative residual means retreat from the previous local plane.
- Actual same-road slides, available only *after* move_and_slide, appeared
  in 0/102 matched loss
  frames versus 102/102 healthy.
  All 12/12
  recorded genuine cap arrivals had a named guard slide. There were
  6 stock flags with an actual
  cap slide. The receipt records separate owner/wall/velocity data for
  all 12 first cap contacts, including misses in the
  forward same-road samples; a cap contact is not a lost road owner.

Healthy controls were selected in the same trial/brake state within
eight ticks, 0.75 m chainage and 0.35 m/s; the receipt lists reused
controls separately. These data do not give a force schedule or
operational early classifier. The mounted stock protocol includes
neither deliberate ollies nor genuine natural crest release controls.
PC27, both outer stops, stock thresholds and every published route are
unchanged.

## Reproduce in a disposable exact checkout

Apply the observational patch only to an imported Godot 4.8 checkout at
the stated revision. It adds probe output and does not affect rider
inputs or replace any stock telemetry.

    git apply docs/breakwater-docks/qa/n03-arm5-native-continuity.patch
    env -u E03_CONTACT_QA -u E03_DEBUG_DRAW_QA N03_ARM5_CONTINUITY_QA=1 \
      godot --headless --disable-render-loop --fixed-fps 60 --path . \
      -s tests/breakwater_r74_e02_native_ride.gd -- \
      res://examples/breakwater_r74/n03_pc27_reach/N03PC27ReachQA.tscn \
      n03_center_at n03_right_at N03Arm5Carriageway/Collision n03_terminal_guard \
      425.25 500.75 3.65 --unbraked-hold > /tmp/n03-arm5-continuity.log
    test "$?" = 1  # The known stock gate still fails.
    python3 docs/breakwater-docks/qa/reduce_n03_arm5_native_continuity.py \
      /tmp/n03-arm5-continuity.log
    git apply -R docs/breakwater-docks/qa/n03-arm5-native-continuity.patch

See the [reduced evidence](n03-arm5-native-continuity.json) for cohort
definitions, original capsule witness, owner coverage and before/after
classifications. None of these measurements changes source gameplay.
