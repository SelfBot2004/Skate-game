# Breakwater R7.4 assembly, staged import checkpoint
Open BreakwaterR74Assembly.tscn directly. This is a new R7-space
construction view, not an overlay on the older playable BD-04. It
uses the R7 datum and x east / z south coordinate convention.
It is not the user-facing Ramp Lab or a finished playable R7 map.

## Integrated in the scene
- R7.1 heightfield, with R7.4 profile/platform overrides loaded as data.
  Harbour water is noncolliding; H03 and H03D planned excavations are
  cut in both render and collider. No terrain spans the missing samples.
- The E01/PC02 street slice is now placed against the macro formation, with an exact oriented cut and 2 m terrain feather. PC02 still needs visibility, swept-path, drainage and grade sign-off.
  E01 has a candidate asphalt finish reusing the documented CC0 Asphalt033 albedo
  and packed normal/roughness; two filled repairs are material-only, not wheel obstacles.
  This finish needs on-renderer visual acceptance; headless checks verify binding and colliders only.
- B01–B27 permanent building shells at actual planned positions. B03’s south and B25’s north entrance corrections are applied. These are not finished or accessible interiors.

## Staged, not live map placements
- Tevy freight yard dressing prefab (CC0, three models, texture dependency
  files and credits included). Needs a level 14×10 m reserved freight pad
  and physical player separation; it has no obstacle collisions by design.
  Desktop survey candidate: LU02 north of B25. Macro-height fit only;
  confirm the finished pad, fencing, and servicing before placing it.
- Original timber kicker and landing kit, reusable and separately playable
  in modules/breakwater_jump/preview.tscn. Requires a verified level
  placement corridor and app/device testing before enabling in the live map.

- H07/T34 terrace step-up in modules/h07_t34/T34StepUp.tscn is a separate
  test fixture. It passed 327 surface checks, 9/9 catches and ride-outs, a ground
  bypass and braking. Do not place it on the R7.4 map before verifying its
  approach, landing and bypass at the installed grade.

BD-04 practice on the main menu is unchanged by this construction scene.
Do not interpret a passing load/ray test as production visual acceptance,
a UK code sign-off, native Android performance, or completion of R7.4.

## Desktop engine checks
- tests/breakwater_r74_import_gate.gd: assembly loads with 27 shells and 19,628 formation triangles.
- tests/breakwater_r74_street_tiein_gate.gd: 11,198 checks pass; 4,836 roadway rays, no underlying duplicate terrain hit, worst sampled side/cap transition error 0.22 mm.
- modules/breakwater_jump/gate.gd: 945 profile rays and 9 clean rider trials on its standalone pad.

Export checks: include `*.json,*.heights` or equivalent explicit paths. A default
all-resources Linux PCK omitted the existing BD-04 `.heights` data, while the
explicit include restored all six checked data files byte-for-byte. This is not an
Android export test.

## Expanded E01 and K3 closed QA scene
Open BreakwaterR74ExpandedQA.tscn separately. It lengthens E01 from 21 m to
30.4 m and joins the south K3-03 path to the same terrain cut. Neither
this closed scene nor the original R7 assembly is selectable in the game.
The E01 endpoint is not a through road. Do not open PC02, add traffic or
release the adjoining W6 footway without the grades, drainage and safety checks.

- tests/breakwater_r74_expanded_tiein_gate.gd: 15,301 checks passed. 5,893
  area probes each found exactly one surface. Worst sampled seam difference
  0.413 mm; both dry excavations remain open. Feather grade is not an
  accessibility certificate.
- Expanded E01 now uses longer road-only collision faces between the exact
  surveyed-plan profile stations. The render mesh, bank and kink controls,
  PC02 kerb transitions, other streets, and shared terrain cut are unchanged.
  The footways and kerbs have a finish with concrete texture and visual joints,
  not grooves or raised collision edges. The angled K3 spur keeps plain paving.
- tests/breakwater_r74_expanded_ride_probe.gd -- --extended: all 16 closed
  QA coasts at 3/4/5/6 m/s in both directions and on both sides stayed
  grounded, stayed on pavement and braked. The fixture explicitly opts
  into a 3 mm capsule sweep on the named shallow road; default riding
  behavior is unchanged. The pure-collider control (add --control)
  eliminated the 6 m/s eastbound lift, but westbound still has intermittent
  dropped contact flags without the scoped sweep.
- tests/breakwater_r74_rolling_contact_negative_gate.gd: eight ollies and
  a 0.9 m actual drop had identical opt-in and control trajectories.
  No road launch or drop uses the tiny rolling correction.
- PC02, through-traffic and public access remain held. Neither the
  isolated W6 north-footway proposal (steepest face 9.85%) nor the LU02
  staff-gate connection has a complete verified grade and clearance route.


## Freight coordination preview
The optional `art/bd04/freight/LU02FreightPadPreview.tscn` shows original
fenced-pad blockout and the three CC0 freight models. Godot checks found
all 1,080 perimeter contacts, three locked gate contacts and the floor.
No site placement is enabled. The fitted candidate north of B25 requires
a separated staff/service connection, a final drained slab and clearance
verification against the live railway and players. Do not place a second
pad collider above existing terrain.

B03 and B25 now have individual facade treatments: buff masonry and frosted
glazing at the staff building, and folded green cladding with a red-brick
plinth on the rail side. The doors remain closed. The facade A/B gate passed
114 checks including unchanged collision, roof bounds and threshold markers
for all 27 shells. Masonry reuses the credited Poly Haven Worn Brick Wall
adaptation. Approach grades and field routes remain held.

## Closed H07 / T34 terrace QA
`BreakwaterR74H07QAPreview.tscn` seats T34 into the real surveyed formation,
not a duplicate slab: a 12 × 5 m pad and a 1.5 m graded collar replace the
macro surface. It is not in the map selector. The nose/side closures retain
the site clearance and an uninterrupted western bypass. Timber grain, board
joints, weathered end flashing and CC0 concrete are visual only.
Run `tests/breakwater_r74_h07_t34_geometry_gate.gd` in Godot at 60 Hz to
recheck the single support surface and its seams. The invalid-pose gate
intentionally logs a rejection and tests that the original ground remains.
The strict ride gate deliberately fails on the current candidate: a glancing
catch at 4.5 m/s rebounds, and several starts/bypass runs drop contact for
one or two ticks. Overspeed and rollback need protected recovery space.
Do not claim readiness from the 9 completed landings, or open site access
(the planned 3 m west access can conflict with the T35 reservation).

The two E01 filled repairs now use distinct irregular shapes and closed
surface seams, with nonperiodic wide-area grading of the existing road scan.
This is material-only; ground height and ride behavior did not change.

## Closed comparison scenes: eased H07 lip and B25 staff threshold
- Open `BreakwaterR74H07CopedQA.tscn` for a 0.50 m, 22 mm eased landing
  lip. The original H07 scene remains available as the exact control,
  and the standalone ramp's default is unchanged. Original width, gap,
  plateau height and takeoff remain. The eased lip cleared all nine
  standard catches/rollouts, and peak post-catch lift was under 3.7 mm.
  In the extended sweep the worst lift dropped from 103.48 mm to 50.66 mm.
  Floor flags and some low-speed obstruction/exit conditions still fail:
  both H07 variants remain closed. Use the same ride gate with `-- --dense`
  after the optional `res://` scene argument for exact comparisons.
- A material-only service flank has weathered asphalt, a repair and a flush
  inspection-plate cue on the existing terrain, at least 1.65 m away from the
  ride reserve. No new collision or declared vehicle use.
- Open `freight/B25ClosedLanding.tscn` for the graded north door approach
  at the original B25. The graded surfaces replace the raster rather than
  overlay it, preserve the 1.159 m threshold and stop at the locked leaf.
  The Godot gate `freight/landing_fixture.gd` passed all 3,388 assertions,
  including 24 approach sweeps and five blocked door sweeps. W401, the
  freight gate, unverified edges and public circulation are still held.

## Additional closed map sections
- **Workshop hardstand (Y04):** `y04_closed/Y04ClosedWorkshop.tscn` fits the
  registered 45×42 m yard to the original grade. Fourteen original grouped
  workshop assemblies keep tool storage, returns, stock and metal salvage
  outside the internal working lane. Gate `y04_closed/y04_gate.gd` checks
  the 6 m service opening, locked perimeter, real maintenance sweeps and
  terrain joins. The service opening is not enabled.
- **West bowl walkway (K3-16):** `BreakwaterR74K316QAPreview.tscn` places
  3.5 m paving and the 3 m bowl branch on real graded terrain. No bowl
  collision is supplied; it keeps the existing excavation and stops
  at a physical guard. Run `tests/breakwater_r74_k316_geometry_gate.gd`
  and the separate ride gate with `-- res://tests/data/breakwater_r74_k316_route_qa.json`.
  The main straights passed 12 coasts and six stops at walking-priority
  speed. The branch stopped all six riders at the guard, but it still
  has grounding/contact failures and is not open.
- **T12 garden pump berm:** `BreakwaterR74GardenBermQA.tscn` replaces
  only the registered 3×10 m terrain footprint. Smooth concrete conforms
  to the 4 m, 0.45 m rise. The geometry-only gate passed 3,417 tests with
  0.52 mm maximum seam error. All 18 coast-and-brake trials crossed the crest and stopped; full rider tests remain red for contact
  dropout. The berm is not in the game selector.
- The K3-16 external maintenance apron is a render-only yard surface with
  a recessed-looking service trench, patched panel and pull-box lids, with
  no change to the native collider. Optional art review
  `service_art/QuaysideEquipmentQAPreview.tscn` shows the original cabinet,
  cable pedestal and pallet crate. The raised props are not placed in the
  map or given runtime collision until a real isolated pocket is proved.

## Combined private district, checkpoint 10

Open `BreakwaterR74ClosedSectorsQA.tscn`, or `review/BreakwaterDistrictReview.tscn`
for five named view stops. One macro owner now coordinates the E01 road,
H07 terrace, K3-16 walkway, and Y04 workshop with VA-Y04 approach. This is
a single imported Godot scene, **not a route connecting every section**.
Neither the older Dock practice nor the live game’s map picker was changed.

- 4,467 actual physics checks pass across 4,353 exact-comparison columns:
  no sampled overlapping ground or height drift. Both non-opening controls
  reject their intentionally removed/doubled collision. 81 N04 setback
  columns remain single macro-only. The workshop gate and H03 guard stay.
- Exact face arrays match for five local surfaces, including the isolated
  yard and approach. A separate scene-entry gate checks the existing Dock
  practice through its actual menu without loading the combined district.
- The Y04 modelled fitout adds 66 pieces across four work groups inside
  already blocked footprints. 2,148 native fitout checks in the combined
  scene leave all 1,606 sampled ground/gate/obstacle contacts identical.
- The existing genuine 3 mm bounded contact check is used only in north
  K3-16 QA when explicitly assigned to its shallow paved body. The wider
  supported-case suite now passes 24/24; `--unassisted` reproduces 18/24.
  The designed 18/18 remains green; all eight K3-16 ollies remain identical
  with and without the opt-in. No global rider changes.
- No release, map picker change, Android build or device performance claim.
  All cross-yard public/vehicle routes still need surveys and verification.

From an imported Godot 4.8 project, run the closed sectors and exact-face
gates in `tests/`, and compare actual rider traces with:

    python3 tests/compare_breakwater_closed_sectors_rides.py . /tmp/r74-ride-evidence

## Guarded north bend, checkpoint 11

Open `review/BreakwaterBendReview.tscn` and select **Bend QA** for the closed
north-bend site. The smoothed 24.99 m strip joins the existing 49.50 m
K3-16 pavement to make 74.49 m of continuous *geometry*. This is not a
playable-map entry. The unchanged checkpoint 10 assembly and five-stop review
remain available as controls.

- The 3.50 m pavement has its surveyed 1.5% crossfall and shares one terrain
  owner with the rest of the private district. The exact works envelope is
  1.06 m clear of the H03 excavation and 4.88 m short of N02.
- Real guards preserve the old H03-2 closure, return along the near H03
  corner and stop the new strip before N02/PC12. This is not a guarantee
  about routes outside this locally protected site. The freight approach
  and workshop gate remain held.
- New asphalt reuses the credited CC0 ambientCG Asphalt033 maps already in
  the project. The asphalt blends into the old colour at the weld, with an
  irregular utility repair and a separate filled pothole. These are
  flush shader details. Visual hardware and reflectors fit within the
  physical guards so they don't narrow the ride line.
- Static geometry and barrier checks passed. The riding gate requires
  continuous native capsule contact: all 12 normal runs traversed and braked
  but reported floor dropouts. All three missed-brake riders hit the N02
  barrier; all three wrong-turn riders hit the H03 return, but the wrong-turn
  trials also reported floor flags. The bend stays closed.
- A test-only welded floor body plus the existing 3 mm capsule rule improved
  normal strict rides to 11/12, not to acceptance. Neither the temporary
  weld nor a new contact opt-in is enabled in the scene. Do not widen the
  general contact threshold to turn this gate green.

The old suites can be reproduced with
`python3 tests/check_breakwater_closed_district.py . evidence-core --candidate res://examples/breakwater_r74/BreakwaterR74BendQA.tscn`.
The reproducible bend gates live under `tests/` with names containing
`bend`. Pass the bend scene after `--` to the closure and art gates for
full merged-scene checks rather than their standalone fixtures.

## Closed freight district, checkpoint 12

`BreakwaterR74FreightDistrictQA.tscn` loads the preserved north bend, E01
and H07, the W6 footway, LU02 despatch, and the Y04 workshop in one map.
The closed previews are not a through ride or a live map-picker choice.
They all use just one underlying terrain owner.

- W6 is clipped into the same formation. All 15,108 combined W6 native
  checks passed, including 12,549 local floor columns without gaps or double
  floors. Maximum sampled seam difference is 0.678 mm; existing E01 road
  and kerbs are byte-equal and 16 real E01 ride traces matched controls.
  The W6 grade and held PC02 crossing have not been released.
- LU02 uses the original grade under the 14 × 10 m pad, not an extra layer.
  Existing freight fittings and nine pallets sit inside. Its locked staff
  gate stopped the real test capsule (and removing only that gate cleared
  the exact same sweep). No exterior road or freight traffic is connected.
- Y04 gains two separately credited Tevy CC0 scaffold bays and four new
  stock/returns paint zones. These are stored components, not climbable
  scaffolding. Two local blockers remain outside the existing aisle; all
  1,272 original route and gate samples stay unchanged. Paint clips directly
  to the local concrete faces without new collision or clearance loss.
- Cross-scene retained-ground gate: 2,422 checks, max sampled old-ground
  change below 0.020 mm. Stock scene, character controls, barriers and menu
  remain unchanged. No Android/device result is implied.

Combined checks: pass the new scene URI following `--` to
`tests/breakwater_r74_lu02_native_gate.gd`,
`tests/breakwater_r74_y04_scaffold_gate.gd` and
`tests/breakwater_r74_freight_district_retention_gate.gd`. For the W6
gate use `examples/breakwater_r74/w6_native/closed_gate.gd -- --combined res://examples/breakwater_r74/BreakwaterR74FreightDistrictQA.tscn`.

## H03 closed bowl, checkpoint 13

Open the optional `review/BreakwaterH03Review.tscn` and choose **H03 Bowl**.
The exact 64 × 56 m H03 reserve now has an authored single-floor concrete
shell; the deep pocket reaches the six-metre design depth, with an R5
lower section and a two-metre shallow shelf. The existing west/northwest
closures are retained and the other sides now have a continuous physical
prototype perimeter. A near-flush sump cover is visual only. There is no
drainage connection, no H03D work, no public access, and no map-menu change.

Geometry: 11,588 native assertions including 8,989 distinct interior floor
columns, no detected duplicate floor, and 404 rim-pair measurements. The
standard barrier test adds 110 actual capsule sweeps. Weathered finish,
far-east inspection paint and sump cover do not change native floor rays.
The attached offline diagram shows actual shape and section, not final
shader quality or phone performance.

Rides: 8/8 shallower replays pass. Four deep approaches and four low-speed
rollbacks stay inside and stop, but none passes strict continuous ground
contact. A separate held survey tested two internal graded exits with
adequate terminal braking, but strict ascent checks failed. Neither exit
was installed. Keep both HA-H03 entrances and all adjacent holds closed.
Reproduce native rides with `tests/breakwater_r74_h03_ride_gate.gd -- res://tests/data/h03_ride_cases.json`
(expected exit 1 on the unresolved deep cases).

## Whole closed district, checkpoint 14

Open `review/BreakwaterWholeDistrictReview.tscn` for nine review stops with
H03, W6, LU02, Y04, E01, H07 and the K3-16 route in one scene. This is
an optional construction review, not a release or a continuous ride among
those parcels. It uses one macro formation and the exact inherited H03
bowl inside its existing cut. Prior closed H03 and freight scenes keep
their original access, geometry and lighting defaults.

- A pristine checkpoint comparison retains all 391 freight and 71 bowl
  non-macro physical shape fingerprints. No sampled height, contact point
  or normal moved across 20,192 native columns. One exact-height B03 tie
  can return either existing face in the query; both still coincide as in
  the baseline. The injected duplicate and removal controls detect changes.
- The optional whole-district lighting adds a procedural coastal sky,
  cool ambient fill, a matched key light and subtle distant haze. There
  is still one environment and one sun. Headless tests checked attachment
  and direction, not native GPU appearance or phone performance.
- Three original inspection plates sit inside existing H03, LU02, Y04
  guard volumes. They add no colliders or directions through a gate;
  all 1,247 floor/closure comparisons remained exact.
- Full native replay outcomes still match the predecessor: 38 bowl and
  bend records across three suites and their guard checks. Eight shallow
  H03 rides pass; deeper cases, rollbacks, uphill exit studies and K3-16
  contact cases remain in closed QA. No controller or contact rules changed.
  The gentler surveyed internal exits remain **uninstalled** even though
  they reduce strict-contact dropouts: lower counts are not acceptance.

Run `python3 tests/check_breakwater_whole_district.py . evidence-whole`
for the integrated matrix. It accepts documented held ride outcomes only
when their named native checks match, not arbitrary engine/script errors.
The H03 whole-district geometry gate compares against the freight fixture
without a bowl (the two changed W6 positions and scaffold are not false
positives against the older pre-freight control). The independent A/B
snapshot additionally keeps both older checkpoints' exact records.

## N02 closed cross-port road, checkpoint 15

Open `review/BreakwaterN02Review.tscn`, ten optional stations. A 61 m road
prototype (s75–136), 7.3 m crowned carriageway, 120 mm kerbs, full 1.8 m
north footway and restrained furnishings now sit above H03 in the same
Godot scene. The tapered south service edge clears the weighbridge office
and Y08; it is not a through footway. Neither PC12 nor PC37 is open.
Temporary terminal and crossing barriers remain on native collision.

Two irregular asphalt repairs and faded centre dashes are material-only.
The dash shader preserves the PC12/PC37 unpainted holds. The two original
fitted steel light columns use exact surveyed mounting positions, outside
the usable footprint. They are passive models, not a night-time lighting
system. No traffic, crossing, public menu, device or civil-code claim.

Native strict static pass: 23,129 checks with 15,288 unique floor probes
and 462 unchanged prior physical fingerprints. All 36 barrier sweeps
passed. Eight deliberate missed stops all contacted the correct barrier
and stopped; ordinary westbound rides remain held on transient native
floor flags. Test-only same-collider 3 mm recovery passed 32/32 in
independent modes and preserved all eight ollie traces; it is not installed
in this scene. Exact existing E01 16 and K3-16 18 replay results matched.
