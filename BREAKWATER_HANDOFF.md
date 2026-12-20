> **Construction sessions** follow [AGENTS.md](AGENTS.md) for work order, batching and reporting. Use this reference for the affected features. Retain all design, hold, licensing and acceptance requirements.

# R8 continuation entry

> **Current R8 authority (2026-12-20):** Start at [PROJECT_INDEX.md](PROJECT_INDEX.md) and [R8 implementation plan](docs/breakwater-docks/R8/IMPLEMENTATION_PLAN.md). Use `breakwater-road-handoff` as construction baseline, not `development`. Keep R7.4 geometry, all holds and prior tests. Material below is retained for historical requirements and commands; where branch selection, sequencing, map priority or progress conflict, R8 governs. No new runtime approval.

Snapshot: 2,199.921 m road preview; 1,633.086 m outstanding (663.157 m within registered holds); 1,350.272557 m standalone path evidence; 8/25 junctions with closed-preview evidence in workflow ledger; all ordinary access held. 40/315 asset types native or visual preview, 273 unmapped. Live workflow ledger prevails over historical figures below. Preserve existing fixture instructions. No runtime scene changed.

---

# Breakwater Docks road handoff

This branch contains the complete recovered Checkpoint 22 source and subsequent closed road infills. It is a continuation point for development, not a release. The separate `development` branch has two newer isolated hero-ramp prototypes; they are not part of this recovered test baseline.

## Current closed road build-outs

These Godot fixtures show the newest measured carriageway changes. Open
each independently; do not layer whole fixtures on top of one another.

| Opt-in fixture | New surveyed asphalt | What is connected in that preview |
| --- | ---: | --- |
| [N01 north](examples/breakwater_r74/n01_north_join/README.md) | 3.00 m | 130.50 m freight spine; original outer stops |
| [N02 early](examples/breakwater_r74/n02_early_join/README.md) | 3.00 m | 62.50 m lower N02 |
| [N02 Lamp 03](examples/breakwater_r74/n02_lamp03_join/README.md) | 2.75 m | 116.25 m separate preview; existing crossing panels retained |
| [N02 K3-19](examples/breakwater_r74/n02_k319_join/README.md) | 2.75 m | 31.25 m closed connection alongside the protected path |
| [N02 Lamp 12](examples/breakwater_r74/n02_lamp12_join/README.md) | 2.50 m | 67.25 m upper N02; tapered verge |
| [N03 compact approaches](examples/breakwater_r74/n03_compact_batch/README.md) | 23.00 m | Three separate full-width capped sections |
| [N03 P03 west](examples/breakwater_r74/n03_p03_west_join/README.md) | 2.75 m | 18.75 m closed approach; stock ground-state flags still fail strict approval |
| [N03 guarded arms](examples/breakwater_r74/n03_arm_reaches/README.md) | 4.25 m | Two full-width extensions; original through closures retained |
| [N03 early link](examples/breakwater_r74/n03_early_link/README.md) | 2.50 m | 76.00 m continuous closed section; original end barriers and PC11 reserve retain their protection |
| [N04 basin approach](examples/breakwater_r74/district_extra_roads/README.md) | 9.00 m | Independent capped approach, no repeat credit for older west pavement |
| [N05 shed link](examples/breakwater_r74/n05_shed_link/README.md) | 2.75 m | 16.25 m continuous closed road; the W6-B04 route and ACC-B04 entrance floors are unchanged |
| [N05 stores link](examples/breakwater_r74/n05_stores_join/README.md) | 2.75 m | 29.00 m continuous closed section; B03 and B04 footways and thresholds remain protected |
| [N06 J14 approach](examples/breakwater_r74/n06_j14_approach/README.md) | 4.25 m | 12.75 m continuous capped approach; J14 and K3-13 held |
| [N07 B05](examples/breakwater_r74/n07_b05_link/README.md) | 6.25 m | 85.25 m capped road; B05 pedestrian access and PC07 held |
| [N07 terminal trims](examples/breakwater_r74/n07_endcaps/README.md) | 0.99 m | Extends the existing closed road at both ends; PC07 and B05 protected |
| [N10 staff parking](examples/breakwater_r74/n10_parking_approach/README.md) | 19.00 m | New capped access; parking bays, aisle and footway preserved |
| [N12 west](examples/breakwater_r74/n12_west_approach/README.md) | 5.50 m | 28.25 m capped N12 with a compact verge |
| [E02 held extension](examples/breakwater_r74/e02_held_extension/README.md) | 1.75 m | 94.75 m continuous capped freight approach; E05 and WST15 clear |
| [E04 P71](examples/breakwater_r74/e04_p71_approach/README.md) | 5.00 m | 25.75 m E04, stopped before the driveway |
| [E04 service bend](examples/breakwater_r74/e04_service_join/README.md) | 35.25 m survey chainage | 77.25 m continuous survey coverage; actual new centreline about 31 m |
| [E05 west approach](examples/breakwater_r74/e05_west_reach/README.md) | 5.50 m | 21.00 m continuous closed road with both footways; J19 and PC18 held |
| [E05 east](examples/breakwater_r74/e05_east_reach/README.md) | 10.00 m | 55.50 m E05, with E02/J18/PC50 held |
| [E06 P72 entrance](examples/breakwater_r74/e06_p72_shared_grade/README.md) | 4.25 m | 46 m of closed geometry, including 6 m of separately recorded shared-grade pad |
| [R401 P74 entrance](examples/breakwater_r74/p74_held_access/README.md) | 12.75 m | Separate carriageway and flush driveway throat, all three ends closed |
| [R402 eased corner](examples/breakwater_r74/r402_corner/README.md) | 7.50 m survey chainage | 25.50 m along the surveyed route, 7 m asphalt with both 1.8 m footways |
| [R401 J25 spur](examples/breakwater_r74/j25_spur_join/README.md) | 7.081 m | New asphalt behind retained works screens; no through route |
| [R404 freight approach](examples/breakwater_r74/r404_freight_approach/README.md) | 4.45 m | Full 7 m road in a separate test scene with two physical end closures |

The [J25 alternate inbound pad](examples/breakwater_r74/j25_inbound/README.md)
adds a 2.25 m approach inside an independently reviewed shared-pad
fixture. It is not included in the unique full-width road totals or an
approved route through J25. No APK or playable map change is implied.

The [J24 isolated pad](examples/breakwater_r74/j24_pad/README.md) has three
physical closures. It preserves W402 and both crossing reserves; it is not
a through connection and contributes no road metres. The [N04 / VA-Y04
grade specimen](examples/breakwater_r74/n04_va_y04/README.md) matches
existing pavement edges in a standalone native kernel; it is not co-mounted
with the full district, and proves no new walking or driving route.

## Latest road and junction trials

See [connected road and junction previews](docs/breakwater-docks/qa/ROAD_JUNCTION_LINK_PASS.md)
for the N02 and N04 joins, N08 approaches and the J19/J22/J25 native
fixtures, with current mileage and exact entry points. These remain
separate opt-in test scenes, not updates to the playable build.

## Persistent road and footway work

Start from the [road and path workflow](docs/breakwater-docks/qa/ROAD_PATH_WORKFLOW.md)
and [reproducible surveyed queue](docs/breakwater-docks/qa/road-path-workflow-status.json).
The [live road ledger](docs/breakwater-docks/qa/road-link-pass-progress.json)
is the source for current road length, not the older staging checkpoint
below. It counts tested sections once across separate fixtures; that
does not make them one connected or playable map.

## Run from the repository root

Use Godot 4.8. Import first, then run the combined collision gate:

```sh
godot --headless --editor --import --path . --quit
godot --headless --path . --disable-render-loop --fixed-fps 60 --script res://tests/cp22_recovered_three_gate.gd
godot --path . res://examples/breakwater_r74/BreakwaterR74RecoveredThreeQA.tscn
```

The [historical staging checkpoint](docs/breakwater-docks/R7.1/R74_Road_Staging_Public_Handoff.json) recorded 1,174.65 m in 36 documented spans across 12 of the 22 surveyed roads. That is held geometry, not a finished network: the total survey is 3,833.007 m, with no approved junctions or crossings. The [original CP22 ledger](docs/breakwater-docks/R7.1/R74_Road_Staging_CP22.json) remains unchanged at 593.4 m. See the [repeatable ledger command](docs/breakwater-docks/R7.1/ROAD_NETWORK_DELIVERY.md).

The [three-road fixture](examples/breakwater_r74/RECOVERED_THREE_QA.md) adds 41.5 m of held pavement and has passed 41,596 geometry and collision checks. R401 Central and E03 Central remain separate fixtures; the ledger counts their distinct chainage, not a connected preview.

## Road-link batch: west freight spine and E02

This batch [inventories all 24 same-road gaps](docs/breakwater-docks/R7.1/ROAD_LINK_BATCH.md)
against the unchanged 36-span staging ledger. It is not a release or a
cross-junction opening. The [arterial screen](docs/breakwater-docks/qa/arterial-link-screen.json)
rejects direct welds at the four existing R401/E05 gaps, and the
[district screen](docs/breakwater-docks/qa/DISTRICT_LINK_SCREEN.md) includes
the native N04 workshop-access rejection plus the approximately 100 mm
N02 portal height mismatch. The separate
[junction/crossing audit](docs/breakwater-docks/qa/JUNCTION_CROSSING_DEPENDENCIES.md)
covers 25 held junctions and 52 crossing sites without opening any.

Follow-up checks: the [native N08 drain A/B](docs/breakwater-docks/qa/N08_DRAIN_REJECTION.md)
rejects both meshes for new stock-rider grounding flags. The
[J19 native-portal preflight](docs/breakwater-docks/qa/J19_MINI_PREFLIGHT.md)
rejects a flat tie into E03/E05: the turn plan fits, but a flat surface
would lose the crown and leave a step at the footway. Neither test
changed the build or opened a hold.

### Newly connected in opt-in trial scenes

| Road | Original gaps filled | Continuous test road | Route carried forward |
|---|---|---|---|
| N01 | s102.25–107.50, s129.25–136.50, s162.00–167.75 (18.25 m) | s80.50–192.50 (112 m) | 7.3 m asphalt and both kerbs; alternating temporary lamp-side shoulders, not a continuous footway |
| E02 | s79.00–96.00 (17.00 m) | s52.00–145.00 (93 m) | 7.3 m asphalt and both 1.8 m walks, realigned locally around WST15 |

All four original N01 previews and the two original E02 sections
remain available; existing outer closures and reservations stay in place.
The earlier 5.25 m N08 link is separate from these four new fills.
No scene here is wired into the Android or default game.

**N01:** See the [native gate and footprint](docs/breakwater-docks/qa/n01-join-trial-native.json)
and [unaltered stock-rider results](docs/breakwater-docks/qa/n01-join-trial-stock.json).
71,523 assertions, 1,950 exact shared vertices, 774 reserve footprints,
0.565 m nearest lamp clearance. All 18 full traversals crossed all three
former gaps in both directions and all 30 stops completed, with no missed
wheel rays. Strict stock: **17/48**; 293 contact flags including 88 across
the three former gaps (1, 60 and 27). Not ride-ready.

**E02:** See [trial setup and measurements](examples/breakwater_r74/E02_WST15_JOIN_TRIAL.md).
43,594 assertions and 773 reserve footprints; WST15 stays 1.267 m clear.
All 18 full traversals and all 30 stops completed, with no missed wheel
rays. Strict stock: **25/48**, with 272 same-pavement contact flags (57 in
the former gap), so neither link is approved for the playable build.

For N01, run from the repository root:
```sh
R401_NATIVE_FOOTPRINT=/tmp/n01-join-native.json godot --headless --disable-render-loop \
  --fixed-fps 60 --path . -s tests/r401_central_recovered_gate.gd -- --n01-join
/usr/bin/python3 tools/breakwater_qa/e03_west_footprint.py \
  /tmp/n01-join-native.json docs/breakwater-docks/R7.1 --n01-join
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74N01JoinTrialQA.tscn \
  r401_central_center_at r401_central_right_at N01JoinTrialCarriageway/Collision \
  r401_central_terminal_guard 80.5 192.5 3.65 --unbraked-hold --full-span-time
```

The 112 m run extends only the test time allowance. Rider thresholds,
collision behavior and defaults have not been changed. A stock-rider
gate exit on retained contact flags does not invalidate the independent
native geometry passes or waive the flags.

## Premade assets: first six-area pass

The [premade pass](docs/breakwater-docks/qa/PREMADE_ASSET_PASS.md) adds
native freight, waterfront, street, gate, workshop and skate dressing.
Both the district assembly and separate dressed E02 trial are opt-in;
the default game and existing closures remain unchanged.

The [full 315-type asset checklist](docs/breakwater-docks/qa/ASSET_PLAN_COVERAGE.md)
tracks which plan rows have native or visual-only evidence and which ones
still need a verified location, source or design check.

The [second asset pass](docs/breakwater-docks/qa/PREMADE_ASSET_PASS_2.md)
adds 75 placements, including the H04 freighter and western side
staging. Its district and two separate verge previews keep the original
roads, crossings, and barriers in place. The 315-type checklist records
plan coverage without equating a preview with a released feature.

The [third asset pass](docs/breakwater-docks/qa/PREMADE_ASSET_PASS_3.md)
adds loading-shed facades, marine and welfare fixtures, B27 plant and a
closed H02 halfpipe prototype. All prior routes and holds stay unchanged.

The [fourth asset pass](docs/breakwater-docks/qa/PREMADE_ASSET_PASS_4.md)
adds Y41 rail freight, B02/B09 waiting pockets, B26 inspection equipment,
Y44 marine repair and a closed H01 quarterpipe trial, plus a separate
N05 service-verge preview. The published game and route holds are unchanged.

## Custom asset placement pass

The [custom six-area asset pass](docs/breakwater-docks/qa/CUSTOM_ASSET_PASS.md)
adds freight and rail stock, quay utility details, B27 plant stock, and
separate locked workshop and campus previews. It changes neither the road
and barrier geometry nor the game's default scene.

The [second custom pass](docs/breakwater-docks/qa/CUSTOM_ASSET_PASS_2.md)
extends the preview with five more district dressing mounts and a separately
held B14 welfare frontage. Existing roads, barriers and the default game
scene stay unchanged.

## Heavy surveyed road batch

The [heavy road preview](docs/breakwater-docks/qa/HEAVY_ROAD_BATCH.md)
adds a separate opt-in district fixture with native pavement and closed
ends. It preserves the default game and holds, and is not another
claim against the older staged-road ledger.

The [road follow-up and J19 pad](docs/breakwater-docks/qa/ROAD_FOLLOWUP_AND_J19.md)
add 60.25 m of distinct capped road in a separate fixture and a native
closed J19 grade pad. J19 does not add credited road length or connect
any existing approaches; the first road batch and default game stay intact.

## Road-completion pass

[Latest road completion QA](docs/breakwater-docks/qa/ROAD_NETWORK_COMPLETION_PASS.md)
records 77.25 new native metres and a separate E05–J19 seam. Across optional
closed fixtures, 1,937.40 m has passed geometry and closure verification
and 1,895.607 m is still unbuilt. The 25 junction and 52 crossing holds in
the main network remain. No default-scene or Android approval is implied.

## Major pavement pass

[Footway and kerb QA](docs/breakwater-docks/qa/MAJOR_PAVEMENT_PASS.md) records 157.27 m of new native pavement in opt-in previews, plus a reusable dropped-kerb kit and verification of both J19 footways. No crossings or road routes were opened.

## Continue here

1. Stage only source-valid road sections against the ledger and surveyed reserves. R401 Central and E03 Central now have independent capped fixtures; neither is an accepted connection.
2. Prove the native terrain seams, preserved clearance and physical caps before integrating any additional piece into the preview. Keep one terrain collision owner.
3. Run stock-rider acceptance before claiming a span is ride-ready. Design and validate junctions and crossings separately; leave them closed until then.
4. Keep the default game and Android release unchanged. Commit the test and evidence with each meaningful pass. Use checked-in notices for asset provenance; don't add restricted downloads or unpublished source references.

### Whole-map build shortlist

The [public shortlist](docs/breakwater-docks/qa/next-road-spans.json) screens
all 22 roads with both full-width path layouts and narrower shoulder
alternatives. It preserves the register holds and excludes current ledger
spans. Multiple options can describe the same metres; do not total them.
N04's s26–35 gap conflicts with loading yard Y05 and s65–76 conflicts with
lamp L-N04-03 at full formation width. N02's s280–288 full-width plan
conflicts with L-N02-10. The E02 s79–96 full-width offset self-intersects;
it needs a purpose-designed throat, not a fill across the existing caps.

```sh
/usr/bin/python3 tools/breakwater_qa/next_road_spans.py --verify
```

The shortlist screens the sampled road formation against 8 m junction
buffers and 6 m crossing-segment buffers on their registered roads.
Other roads keep the original narrow reservations. Native checks still
need to audit the actual collision and both terminal-cap footprints.
The regression test rejects the old R401, N01 and E06 candidates that
came too close to J10, J02 and J20 respectively.

```sh
/usr/bin/python3 tools/breakwater_qa/test_next_road_spans.py
```

### R401 Central (separate fixture)

An additional 11.5 m of full-width carriageway and two footways is staged in a separate capped QA scene. This does not add an open connection or change the three-road preview. The Godot gate passed 14,922 checks; neither stock-rider nor phone acceptance has been run. See [R401 fixture notes](examples/breakwater_r74/R401_CENTRAL_RECOVERED_QA.md).

### R401 long approach (separate fixture)

**79.5 m** of new capped 7.3 m-wide carriageway with two 1.8 m paths,
hard s123.75–203.25, with formation s122.5–204.5. It has its own optional
QA scene and uses the same single terrain owner as the other closed
fixtures. It does not join R401 Central across PC41.

The [native result](docs/breakwater-docks/qa/r401-long-native.json) records
46,070 successful checks, 12,300 floor samples, 36 cap ray hits and
640 retained collision shapes. Actual formation and cap footprints
miss all 256 audited reservations; closest is W404 at 0.425 m. The first
endpoint left only 0.081 m to the six-metre PC41 exclusion, so the built
candidate ends 0.50 m earlier and now leaves 0.563 m. The [stock-rider run](docs/breakwater-docks/qa/r401-long-stock.json) passed
22/48 strict trials. All 18 commanded stops and all 12 unbraked barrier
stops succeeded, but 134 ground-state losses failed the gate. Each still
swept to the same pavement (maximum 1.512 mm); no wheel rays missed.
The span stays capped and Android remains untested.

```sh
R401_NATIVE_FOOTPRINT=/tmp/r401-long.json godot --headless --disable-render-loop \
  --fixed-fps 60 --path . --script res://tests/r401_central_recovered_gate.gd -- --long
/usr/bin/python3 tools/breakwater_qa/r401_central_recovered_footprint.py \
  /tmp/r401-long.json docs/breakwater-docks/R7.1 --long
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  --script res://tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74R401LongClosedQA.tscn \
  r401_central_center_at r401_central_right_at R401CentralCarriageway/Collision \
  r401_central_terminal_guard 123.75 203.25 3.65 --unbraked-hold
```

The [stock contact trace](docs/breakwater-docks/qa/r401-contact-observations.json)
matched the recorded outcome of all 48 trials, including all 10 cap rays.
Of the 122 floor flags in braking trials, **120 occurred before the brake
was applied**, and only two with negative throttle. Across all 134 flags,
each previous tick was grounded and each 3 mm capsule sweep found the same
pavement; one unbraked barrier flag coincided with a wall. The largest motion
away from the prior floor plane was 0.022 mm. This evidence does not prove
the Godot contact root cause, but does not support tuning brake force as
the main fix. The stock rider, gate and caps are unchanged.

To reproduce, append `--trace-contact-inputs` to the stock command above and
save stdout to `/tmp/r401-observations.log` (exit 1 is the unchanged strict
failure). Then run:

```sh
python3 tools/breakwater_qa/r401_contact_observations.py /tmp/r401-observations.log
```

### R401 north (separate fixture)

Another **47.5 m** of capped, 7.3 m-wide carriageway and two 1.8 m footways
is staged at s271.25–318.75 (formation s270–320). The 30,921 native checks passed. The actual formation
and two caps miss all 257 audited reservations; closest is W402 at
0.425 m. See the [geometry and footprint record](docs/breakwater-docks/qa/r401-north-native.json).
The [stock rider](docs/breakwater-docks/qa/r401-north-stock.json) passed
27/48 strict trials. All 18 commanded stops and 12 unbraked caps held.
All 76 ground-state flags found the same pavement within 1.730 mm and
no wheel rays missed. No through connection, freight approval, or Android pass.

```sh
R401_NATIVE_FOOTPRINT=/tmp/r401-north.json godot --headless --disable-render-loop \
  --fixed-fps 60 --path . -s tests/r401_central_recovered_gate.gd -- --north
/usr/bin/python3 tools/breakwater_qa/r401_central_recovered_footprint.py \
  /tmp/r401-north.json docs/breakwater-docks/R7.1 --north
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74R401NorthClosedQA.tscn \
  r401_central_center_at r401_central_right_at R401CentralCarriageway/Collision \
  r401_central_terminal_guard 271.25 318.75 3.65 --unbraked-hold
```

### R401 terminal approach (separate fixture)

**40.25 m** of capped road at s412.50–452.75, with a 7.3 m carriageway
and two 1.8 m footways. The planned 41 m version left only 0.051 m
outside the J10 buffer, so the terminal end was pulled back 0.75 m.
The built footprint is now 0.801 m outside that buffer.
The junction is still closed. The boundary between 1008 and 1004 is a
marking transition, not permission to cross a hold.

[Geometry and reserve checks](docs/breakwater-docks/qa/r401-far-native.json):
28,741 native checks, 720 exact shared
vertices and 776 protected footprints. R401 North's
native results repeated exactly. [Stock rider](docs/breakwater-docks/qa/r401-far-stock.json):
**26/48** strict; all 30 stops passed, with no unexpected
side hits or missed wheel rays. The span stays capped; no Android acceptance.

```sh
R401_NATIVE_FOOTPRINT=/tmp/r401-far.json godot --headless --disable-render-loop \
  --fixed-fps 60 --path . -s tests/r401_central_recovered_gate.gd -- --far
/usr/bin/python3 tools/breakwater_qa/e03_west_footprint.py \
  /tmp/r401-far.json docs/breakwater-docks/R7.1 --r401-far
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74R401FarClosedQA.tscn \
  r401_central_center_at r401_central_right_at R401CentralCarriageway/Collision \
  r401_central_terminal_guard 412.5 452.75 3.65 --unbraked-hold
```

### E06 workshop approach (separate fixture)

**26.75 m** of capped workshop access at s9.75–36.50, with 5.5 m
of asphalt and two 1.8 m footways. The approach starts outside the J20
buffer and ends before the P72 staff court; neither is open. The
actual footprint clears J20 by 0.501 m
and P72 by 0.516 m. Only this fixture uses the narrower
cross-section.

[Geometry and reserve checks](docs/breakwater-docks/qa/e06-workshop-native.json):
22,970 native checks, 510 exact shared
vertices and 769 checked footprints. The earlier
R401 terminal result repeated exactly. [Stock rider](docs/breakwater-docks/qa/e06-workshop-stock.json):
**24/48** strict and all 30 stops, with no missed wheel
rays or unexpected side hits. All 230 floor flags occurred towards lower
chainage, including 80 unbraked coasting flags. Every flag still found the
same pavement within 1.512 mm. The span stays capped; no Android acceptance.

```sh
R401_NATIVE_FOOTPRINT=/tmp/e06-workshop.json godot --headless --disable-render-loop \
  --fixed-fps 60 --path . -s tests/r401_central_recovered_gate.gd -- --e06-workshop
/usr/bin/python3 tools/breakwater_qa/e03_west_footprint.py \
  /tmp/e06-workshop.json docs/breakwater-docks/R7.1 --e06-workshop
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74E06WorkshopClosedQA.tscn \
  r401_central_center_at r401_central_right_at E06WorkshopCarriageway/Collision \
  r401_central_terminal_guard 9.75 36.5 2.75 --unbraked-hold
```

The [directional contact study](docs/breakwater-docks/qa/e06-contact-observations.json)
repeated all 48 stock outcomes unchanged. All 230 flags occurred uphill on
a measured +0.256–0.347% grade. In 198 shared one-metre bins matched by trial
phase, target speed and lateral offset, 209 flags occurred uphill and none
downhill. Of 144 braking-trial flags, 139 occurred before braking. None of
the 224 coast/brake flags moved more than 0.098 mm away from the previous
floor plane. The other six coincided with the held barrier. This narrows
the problem to near-contact uphill travel, not a large physical lift or a
fault exclusive to braking; it does not establish the engine cause.

Append `--trace-contact-grade` to the E06 stock command above and save
stdout as `/tmp/e06-grade.log` (stock exit 1 is expected). The separate
negative test checks both grade directions on E06 and a true drop onto a
lower slab of the same collider. Stock and the existing opt-in contact
helper produce byte-identical traces for all eight ollies and that drop.
These are controls only; the helper was not enabled for the stock trial
and the road remains closed.

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_rolling_contact_negative_gate.gd -- --e06-workshop \
  >/tmp/e06-negative.log
python3 tools/breakwater_qa/e06_contact_observations.py /tmp/e06-grade.log \
  --negative-log /tmp/e06-negative.log
```

In the [QA-only A/B run](docs/breakwater-docks/qa/e06-contact-ab.json),
the existing same-pavement contact helper improved E06 from **24/48** to
**42/48** strict runs and removed all 224 coast/brake flags. All 24 formerly
passing runs had identical positions, velocities, headings, collision
flags and trial results tick for tick. All eight ollies and the real drop
still matched exactly. The remaining six flags occurred during terminal
wall contact and were not suppressed. All 30 stops and wheel support
checks passed with the helper. This does not change the default rider,
terrain, stock verdict, or capped access.

For the A/B repeat, save the E06 stock command output above with
`--trace-contact-inputs --trace-contact-motion` as `/tmp/e06-stock.log`.
Run the exact same command with the additional `--qa-e06-existing-contact`
as `/tmp/e06-helper.log`. This switch refuses other scenes or carriageways.
Both commands are expected to exit 1 under the strict gate.

```sh
python3 tools/breakwater_qa/e06_contact_ab.py /tmp/e06-stock.log \
  /tmp/e06-helper.log /tmp/e06-negative.log
```

The separate [98-run wide comparison](docs/breakwater-docks/qa/e06-contact-wide-ab.json)
uses four roll speeds (2.01–6.63 m/s), five lateral roll offsets through
±1.84 m, both directions, and 18 unbraked barrier trials. The [wide stock
baseline](docs/breakwater-docks/qa/e06-contact-wide-stock.json) is separate
from the unchanged 48-run record. The opt-in helper went from **55/98 to
93/98** strict passes, with all 55 previous passes unchanged tick for tick.
All 80 rolling trials passed, as did all 58 actual stopping checks, all
wheel-support checks, and the same eight ollies and true drop controls.
The remaining five strict failures occurred on the first contact tick with
the uphill end barrier. Each still had same-road support within 1.161 mm;
the flags were not waived. No change to the stock rider or access.

Repeat with `--wide` added to both Godot A/B runs and to the Python
comparison command. Do not replace the 48-run stock results.

### N01 lower freight approach (separate fixture)

**21.75 m** of capped road at s80.50–102.25, with 7.3 m of asphalt
and two 1.8 m footways. The rebuilt shortlist moved the start back
from s80.00 to protect J02. The actual footprint leaves
0.639 m beyond the J02 buffer
and 2.713 m to the N01 South fixture.

[Geometry and reserve checks](docs/breakwater-docks/qa/n01-approach-native.json):
20,681 native checks, 426 exact shared
vertices, 774 footprints. The N01 South results
repeated exactly. [Stock rider](docs/breakwater-docks/qa/n01-approach-stock.json):
**25/48** strict and all 30 stops; no missed wheel rays or
unexpected side hits. The span stays capped; this is not device acceptance.

```sh
# First export /tmp/n01-south.json with the N01 South command below.
R401_NATIVE_FOOTPRINT=/tmp/n01-approach.json godot --headless --disable-render-loop \
  --fixed-fps 60 --path . -s tests/r401_central_recovered_gate.gd -- --n01-approach
/usr/bin/python3 tools/breakwater_qa/e03_west_footprint.py \
  /tmp/n01-approach.json docs/breakwater-docks/R7.1 --n01-approach /tmp/n01-south.json
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74N01ApproachClosedQA.tscn \
  r401_central_center_at r401_central_right_at N01ApproachCarriageway/Collision \
  r401_central_terminal_guard 80.5 102.25 3.65 --unbraked-hold
```

### N01 west freight spine (separate fixture)

The first staged part of N01 has **25.5 m** of hard roadway (s136.50–162.00),
7.3 m of asphalt and 1.8 m footways on both sides. The two physical caps and
1.25 m terrain ties preserve both lamp reserves (0.517 and 0.789 m clearance)
without opening any of N01’s crossings or junctions.

[Native checks](docs/breakwater-docks/qa/n01-freight-native.json): 22,179
passed, with 4,200 surface rays, 456 exact shared seam vertices and 774
audited footprints. R401 North repeated its geometry result.
[Stock rider](docs/breakwater-docks/qa/n01-freight-stock.json): **33/48**
strict, all 18 coasts and 30 physical stops passed, and no wheel rays missed.
All 34 brief floor-state losses still detected the same pavement within
1.676 mm. The strict test remains failed, so this is closed staging only.

```sh
R401_NATIVE_FOOTPRINT=/tmp/n01-freight.json godot --headless --disable-render-loop \
  --fixed-fps 60 --path . -s tests/r401_central_recovered_gate.gd -- --n01
/usr/bin/python3 tools/breakwater_qa/e03_west_footprint.py \
  /tmp/n01-freight.json docs/breakwater-docks/R7.1 --n01-freight
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74N01FreightClosedQA.tscn \
  r401_central_center_at r401_central_right_at N01FreightCarriageway/Collision \
  r401_central_terminal_guard 136.5 162 3.65 --unbraked-hold
```

### N01 north freight section (separate fixture)

Another **24.75 m** of N01 at s167.75–192.50, with 7.3 m of asphalt and
two 1.8 m footways. The formation (s166.50–193.75) and caps are about
2.94 m from the previous fixture in plan. The two nearest lamp reserves
stay 0.857 m and 0.950 m clear. No crossing or connection opens.

[Native geometry](docs/breakwater-docks/qa/n01-north-native.json) passed
21,906 checks, including 456 exact shared seam vertices, and 774 native
footprint clearances. The first N01 fixture repeated all previous geometry
results. [Stock rider](docs/breakwater-docks/qa/n01-north-stock.json)
passed **33/48** strict trials, all 18 coasts and 30 physical stops,
with no missed wheel rays. All 20 brief floor-state losses found the same
asphalt within 2.043 mm. The strict gate still fails and the ends stay capped.

```sh
# First export /tmp/n01-freight.json with the first N01 command above.
R401_NATIVE_FOOTPRINT=/tmp/n01-north.json godot --headless --disable-render-loop \
  --fixed-fps 60 --path . -s tests/r401_central_recovered_gate.gd -- --n01-north
/usr/bin/python3 tools/breakwater_qa/e03_west_footprint.py \
  /tmp/n01-north.json docs/breakwater-docks/R7.1 --n01-north /tmp/n01-freight.json
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74N01NorthClosedQA.tscn \
  r401_central_center_at r401_central_right_at N01NorthCarriageway/Collision \
  r401_central_terminal_guard 167.75 192.50 3.65 --unbraked-hold
```

### N01 south freight section (separate fixture)

A third capped N01 section adds **21.75 m** at s107.50–129.25, with the
same 7.3 m carriageway and two 1.8 m footways. The closest light reserve
has 0.633 m clearance, and the nearest earlier N01 fixture is physically
2.474 m away. No traffic connection was opened.

[Native geometry](docs/breakwater-docks/qa/n01-south-native.json) passed
20,679 checks, 426 exact shared vertices, 36 cap rays and 774 audited
footprints. The first N01 fixture repeated its prior geometry exactly.
[Stock rider](docs/breakwater-docks/qa/n01-south-stock.json) passed
**35/48** strict, including all 18 coasts. All 18 commanded stops and 12
barrier stops succeeded, with no wheel support misses or unexpected side
hits. The 29 strict floor losses still saw the same pavement within
1.592 mm. The section stays closed; there is no device acceptance.

```sh
# First export /tmp/n01-freight.json with the first N01 command above.
R401_NATIVE_FOOTPRINT=/tmp/n01-south.json godot --headless --disable-render-loop \
  --fixed-fps 60 --path . -s tests/r401_central_recovered_gate.gd -- --n01-south
/usr/bin/python3 tools/breakwater_qa/e03_west_footprint.py \
  /tmp/n01-south.json docs/breakwater-docks/R7.1 --n01-south /tmp/n01-freight.json
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74N01SouthClosedQA.tscn \
  r401_central_center_at r401_central_right_at N01SouthCarriageway/Collision \
  r401_central_terminal_guard 107.5 129.25 3.65 --unbraked-hold
```

### N05 campus approach (separate fixture)

**21.75 m** at s47.75–69.50, with unmarked 5.5 m asphalt and two
1.8 m footways (formation s46.50–70.75). The [native audit](docs/breakwater-docks/qa/n05-campus-native.json)
passed all 20,814 checks, including 384 matching seam vertices and 640
preserved collision shapes. The actual pavement and caps clear the
nearby lamp reserve by 0.848 m, J12 by 0.876 m and PC01 by 1.322 m.
The E06 geometry regression matched all measurements without the optional
export check. [Stock ride testing](docs/breakwater-docks/qa/n05-campus-stock.json)
passed 43/48 strictly: every coast and braking ride, all 30 stopping
checks, and no wheel-ray misses. The five remaining flags all occurred
on the first cap contact; the same asphalt was found within 1.900 mm.
Both caps and all crossing holds remain. No default gameplay change.

```sh
R401_NATIVE_FOOTPRINT=/tmp/n05-campus.json godot --headless --disable-render-loop \
  --fixed-fps 60 --path . -s tests/r401_central_recovered_gate.gd -- --n05-campus
/usr/bin/python3 tools/breakwater_qa/e03_west_footprint.py \
  /tmp/n05-campus.json docs/breakwater-docks/R7.1 --n05-campus
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74N05CampusClosedQA.tscn \
  r401_central_center_at r401_central_right_at N05CampusCarriageway/Collision \
  r401_central_terminal_guard 47.75 69.5 2.75 --unbraked-hold --trace-contact-inputs
```

### N08 link between the two capped stretches (planning only)

The [gap screen](docs/breakwater-docks/qa/n08-gap-screen.json) compares
several layouts for s42.25–47.50 without modifying either scene. The
surveyed full-width join overlaps lamp L-N08-02 by 0.805 m², and the
hard surface still overlaps by 0.054 m² even without the outer tie-in.
Shifting the whole road inside just 5.25 m makes the offsets cross
themselves. A longer road shift fits on paper, but takes the fixed drain
from 0.25 m to 0.95 m from the east asphalt edge.

**Preferred candidate:** leave the road, kerb and west footway on
survey; bend the east footway behind the lamp as a separate 1.8 m clear
walk with its own outer tie-in. A 3.55 m offset still intersects the
lamp reserve. The 4.15 m option with smooth transitions over s19–71
clears it by 0.51 m, compared with the unchanged 0.40 m planning gate.
It leaves the drain setback at 0.25 m and keeps the road alignment
intact. This requires rebuilding portions of both east footways in a
future opt-in fixture. Next check surveyed levels and walking crossfall,
the gutter/drain geometry, and a single terrain collision owner with
safe temporary closures; this screen adds no native geometry or metres.
Both road caps and all junction/crossing holds remain.

```sh
/usr/bin/python3 tools/breakwater_qa/n08_gap_screen.py --verify
/usr/bin/python3 tools/breakwater_qa/test_n08_gap_screen.py
```

### N08 detour levels from native samples (read-only)

The [level screen](docs/breakwater-docks/qa/n08-detour-levels.json) sampled
2,110 collision columns, with both N08 fixtures loaded separately and all
four original cap polygons retained. The existing terrain alone misses
the walk portals by up to 99.63 mm. A ribbon tied to the measured footway
tops passes the sampled level screen (0.182% maximum longitudinal grade,
1.5% crossfall, 18.04% maximum feather grade). The detour and its feather
clear the actual cap footprints by at least 0.821 m in plan.

Two details still block a native splice: the untrimmed inner feather
overlaps the fixed road/kerb by 7.930 m² near the two portals and needs a
single-owner tapered tie-in; the raw terrain under the drain anchor is
56.12 mm above the nominal east asphalt edge. The second measurement is
not the height of an installed grate or pipe invert. Shape the gutter
and grate explicitly and test runoff in a separate fixture rather than
copying the substrate elevation. No scene or ledger changed.

```sh
/usr/bin/python3 tools/breakwater_qa/n08_detour_levels.py --probes >/tmp/n08-probes.json
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/n08_detour_native_samples.gd -- /tmp/n08-probes.json >/tmp/n08-levels.log
/usr/bin/python3 tools/breakwater_qa/n08_detour_levels.py --log /tmp/n08-levels.log --verify
```

### N08 footway-to-kerb taper (plan and existing-scene heights)

The [taper comparison](docs/breakwater-docks/qa/n08-portal-taper.json) keeps
the asphalt and kerb lines fixed and preserves the full 1.8 m east walk.
Where the verge is narrow, the kerb tie and walk tie reuse one edge;
where wide, each ties independently to existing terrain and leaves
51.35 m² between them untouched. The first partition had no overlapping
surface areas but produced 64 triangles with a plan altitude below
1 mm. Reusing the kerb edge over a short approach at each end removes
those slivers, with at most 6.45 mm change to the proposed walk alignment.

Against two independent sets of 834 verge probes and identical native
portal and barrier controls, the revised partition has no area overlap,
no inverted triangles and a minimum triangle altitude of 1.63 mm.
The steepest verge triangle is 12.89%; the footway remains under 0.19%
longitudinally with 1.5% crossfall. It leaves the lamp reserve 0.510 m
clear, and the walk with its working verge remains 0.828 m from the
nearest existing cap. These are proposed vertices and existing-terrain
samples, not emitted native terrain.

The plan also locates the fixed D-N08-02 drain centre **250 mm inside
the carriageway**, measured inward from the east asphalt edge, not in
the verge. A flush grate and runoff profile still need their own design
and tests; do not build a verge grate or take raw ground as the invert.
Both capped road fixtures remain unchanged. No mileage or access added.

```sh
/usr/bin/python3 tools/breakwater_qa/n08_portal_taper.py --probes >/tmp/n08-taper-probes.json
/usr/bin/python3 tools/breakwater_qa/n08_portal_taper.py --snap --probes >/tmp/n08-taper-snap-probes.json
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/n08_detour_native_samples.gd -- /tmp/n08-taper-probes.json >/tmp/n08-taper.log
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/n08_detour_native_samples.gd -- /tmp/n08-taper-snap-probes.json >/tmp/n08-taper-snap.log
/usr/bin/python3 tools/breakwater_qa/n08_portal_taper.py --snap --log /tmp/n08-taper-snap.log \
  --reference-log /tmp/n08-taper.log --verify
```

### N08 continuous carriageway proof (closed trial)

The opt-in `BreakwaterR74N08JoinTrialQA.tscn` joins the two capped N08
carriageways across the **5.25 m** gap, making one **54.50 m** surveyed
section for tests. The 7.0 m asphalt, both kerbs and 1.8 m west footway
continue across the seam. The reusable asphalt material and road profiles
are unchanged. The east side temporarily narrows to an apron by the
lamp: this is **not** the east-footway detour. The drain and east footway
are still unbuilt in this scene, which is not in the playable build.
The two original preview scenes and the old staging ledger are unchanged.

The [native geometry and independent footprint checks](docs/breakwater-docks/qa/n08-join-trial-native.json)
passed all 26,897 assertions, retained all 640 inherited
collision shapes, and kept 0.700 m lamp clearance and 1.514 m crossing
clearance. Ground probes show one pavement owner and no wall at either
former internal cap; both outer holds still stop the rider. All 18 brake
runs traversed the full join in both directions, all 30 stopping trials
stopped, and no wheel rays missed. The [stock rider](docs/breakwater-docks/qa/n08-join-trial-stock.json)
passed only 35/48 strictly: 28 brief contact flags, none inside the join,
all still finding the same pavement within 1.032 mm.
These are not waived. No junction, crossing or playable access opened.

```sh
E05_NATIVE_FOOTPRINT=/tmp/n08-join-native.json godot --headless --disable-render-loop \
  --fixed-fps 60 --path . -s tests/e05_west_recovered_gate.gd -- --n08-join
/usr/bin/python3 tools/breakwater_qa/e03_west_footprint.py \
  /tmp/n08-join-native.json docs/breakwater-docks/R7.1 --n08-join
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74N08JoinTrialQA.tscn \
  n08_south_center_at n08_south_right_at N08JoinTrialCarriageway/Collision \
  n08_south_terminal_guard 17.75 72.25 3.5 --unbraked-hold
```

Separate [drain level screen](docs/breakwater-docks/qa/n08-drain-screen.json):
at both 25 mm and 12.5 mm test spacing, the ordinary crown and a rounded
bowl miss the inlet from the target kerb feed. The asymmetric 12 mm-deep
edge-fed grade drained all 15/29 target kerb samples with no trapped nodes
and 4.695% maximum graded triangle, holding kerb and exterior levels
fixed. Its plan patch remains 1.316 m from the closest old cap. This is
a discrete downhill check of an authored grade, not fluid simulation,
a modeled grate or a wheel test; the proposal is not applied in the join.

```sh
/usr/bin/python3 tools/breakwater_qa/n08_drain_screen.py --probes >/tmp/n08-drain-probes.json
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/n08_detour_native_samples.gd -- /tmp/n08-drain-probes.json >/tmp/n08-drain.log
/usr/bin/python3 tools/breakwater_qa/n08_drain_screen.py --log /tmp/n08-drain.log --verify
```

### N08 lower south-central link (separate fixture)

**24.50 m** at s17.75–42.25, with 7.0 m asphalt and two 1.8 m footways
(formation s16.50–43.50). The [actual native footprint audit](docs/breakwater-docks/qa/n08-lower-native.json)
kept 2.744 m clear of the existing N08 South fixture, 0.848 m from the
nearest lamp reservation, and 1.952 m from Y08. Both stretches stay capped;
the intervening ground has not been welded. All 15,133 native checks
passed, with 640 inherited collision shapes preserved and the previous
N08 South geometry check repeating exactly. The [stock rider](docs/breakwater-docks/qa/n08-lower-stock.json)
passed 36/48 strictly: all 18 coasts, all 30 commanded and barrier stops,
no wheel-ray misses, and 18 independent floor flags on the same pavement
within 1.032 mm. A [separate contact trace](docs/breakwater-docks/qa/n08-lower-contact.json)
matched all 48 stock outcomes and put all 12 braking-run flags before the
brake was applied; the other six occurred on first uphill cap contact.
This is not a reason to tune braking. Not ride-ready; no traffic or
gameplay change.

```sh
E05_NATIVE_FOOTPRINT=/tmp/n08-south.json godot --headless --disable-render-loop \
  --fixed-fps 60 --path . -s tests/e05_west_recovered_gate.gd -- --n08
E05_NATIVE_FOOTPRINT=/tmp/n08-lower.json godot --headless --disable-render-loop \
  --fixed-fps 60 --path . -s tests/e05_west_recovered_gate.gd -- --n08-lower
/usr/bin/python3 tools/breakwater_qa/e03_west_footprint.py \
  /tmp/n08-lower.json docs/breakwater-docks/R7.1 --n08-lower /tmp/n08-south.json
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74N08LowerClosedQA.tscn \
  n08_lower_center_at n08_lower_right_at N08LowerCarriageway/Collision \
  n08_lower_terminal_guard 17.75 42.25 3.5 --unbraked-hold
```

For contact timing, rerun the last command with `--trace-contact-inputs`,
save its output as `/tmp/n08-lower-contact.log`, and run:

```sh
python3 tools/breakwater_qa/r401_contact_observations.py /tmp/n08-lower-contact.log \
  --baseline docs/breakwater-docks/qa/n08-lower-stock.json --pavement N08LowerCarriageway
```

### N08 south central link (separate fixture)

The first checked-in N08 road preview adds **24.75 m** at s47.50–72.25,
with 7 m of asphalt and two 1.8 m footways. The footways stop at physical
caps, before the PC49 crossing reservation and clear of both lamp
footprints and the T28 stunt reserve.

All 14,758 [native checks](docs/breakwater-docks/qa/n08-south-native.json)
passed. Across 773 audited footprints, the closest lamp reserve is
0.596 m from the formation and PC49 is 1.514 m clear. The
[stock rider](docs/breakwater-docks/qa/n08-south-stock.json) passed 40/48
strict trials. All 30 stops passed and no wheel rays missed. Nine floor
flags in lower-end barrier trials found the same pavement within 0.926 mm.
The two failed coast trials hit a downward-facing normal on the road
itself at s60.995, rather than a barrier. Keep the span capped; no
Android test or through access. E05 East repeated its geometry pass.

A [follow-up contact study](docs/breakwater-docks/qa/n08-south-contact-diagnostics.json)
found that all 780 asphalt collision triangles face up; the two contacts
were at mirrored points on a 14 mm strip with backface collision disabled.
Removing the entire raster row cleared those contacts but regressed a
previously passing braking trial, so it was rejected. Instead the local
fixture now flips only the diagonals of the two implicated asphalt quads,
preserving the boundary vertices and road profile. The two coasts now pass
without side contacts, and stock strict acceptance rises from **40/48 to
42/48** on a repeated run. The six lower-cap floor-loss trials still fail.
No gate thresholds, rider code, holds or other routes changed.

To inspect the real collision faces at the original two points:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/n08_south_contact_faces.gd
```

```sh
E05_NATIVE_FOOTPRINT=/tmp/n08-south.json godot --headless --disable-render-loop \
  --fixed-fps 60 --path . -s tests/e05_west_recovered_gate.gd -- --n08
/usr/bin/python3 tools/breakwater_qa/e03_west_footprint.py \
  /tmp/n08-south.json docs/breakwater-docks/R7.1 --n08-south
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74N08SouthClosedQA.tscn \
  n08_south_center_at n08_south_right_at N08SouthCarriageway/Collision \
  n08_south_terminal_guard 47.5 72.25 3.5 --unbraked-hold
```

### E05 east yard return (separate fixture)

The yard return adds **33.25 m** at s122–155.25, with 7 m of asphalt,
two 1.8 m footways and physical end barriers. The shortlist start at
s118.5 cut into the 6 m PC50 crossing reserve. Starting at s122 retains
both footways and gives 0.842 m of clearance to that reserve. The closest
audited footprint is the B09 parcel at 0.453 m.

All 18,328 [native checks](docs/breakwater-docks/qa/e05-east-native.json)
passed, including bidirectional cap rays and 640 retained collision
shapes; all 774 audited footprints retained at least 0.40 m of
clearance. The [stock rider](docs/breakwater-docks/qa/e05-east-stock.json)
passed 25/48 strict trials. All 30 stops succeeded and no wheel rays
missed; all 65 floor flags swept to the same pavement within 1.008 mm.
The section remains capped and is not Android-tested. E05 West repeated
its 9,526-check pass.

```sh
E05_NATIVE_FOOTPRINT=/tmp/e05-east.json godot --headless --disable-render-loop \
  --fixed-fps 60 --path . -s tests/e05_west_recovered_gate.gd -- --east
/usr/bin/python3 tools/breakwater_qa/e03_west_footprint.py \
  /tmp/e05-east.json docs/breakwater-docks/R7.1 --e05-east
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74E05EastClosedQA.tscn \
  e05_west_center_at e05_west_right_at E05WestCarriageway/Collision \
  e05_west_terminal_guard 122 155.25 3.5 --unbraked-hold
```

### E03 West (separate fixture)

A separate **41.75 m** of 7 m-wide carriageway with two 1.8 m footways
is staged at s28–69.75 (formation s26.75–71.00). The s70.25 end nearly
touched J19's 8 m exclusion: the actual collision footprint left only
0.094 m, short of the 0.40 m clearance check. Moving that cap and its
feather 0.50 m back kept both footways intact and preserved the junction
reserve. See the [geometry checks](docs/breakwater-docks/qa/e03-west-native.json)
and the [stock-rider run](docs/breakwater-docks/qa/e03-west-stock.json).

The 37,608 geometry checks passed; all 776 audited reservations retained
at least 0.40 m of clearance. The rider passed 30/48 strict trials.
All 18 commanded stops and 12 unbraked barrier stops succeeded, with
zero wheel-ray misses. All 51 ground flags swept to the same pavement
within 1.892 mm. This section stays capped; no Android testing or
through-route clearance. The earlier E03 Central geometry passed its
unchanged 31,039 checks.

```sh
E03_NATIVE_FOOTPRINT=/tmp/e03-west.json godot --headless --disable-render-loop \
  --fixed-fps 60 --path . -s tests/e03_central_recovered_gate.gd -- --west
/usr/bin/python3 tools/breakwater_qa/e03_west_footprint.py \
  /tmp/e03-west.json docs/breakwater-docks/R7.1
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74E03WestClosedQA.tscn \
  e03_central_center_at e03_central_right_at E03CentralCarriageway/Collision \
  e03_central_terminal_guard 28 69.75 3.5 --unbraked-hold
```

### E03 between J19 and PC33 (separate fixture)

Another separate E03 road section adds **33.75 m** at s89.50–123.25
(formation s88.25–124.50), with 7 m of asphalt and two 1.8 m footways.
The wider reservation preflight rejected s89–129.25: the formation
overlapped both crossing buffers and left only 0.159 m at J19. Moving
both ends kept the full cross-section and left those reservations intact.

All 31,288 [native checks](docs/breakwater-docks/qa/e03-mid-native.json)
passed. The measured formation and terminal footprints clear 776
reservations, including 0.515 m to PC33 and 0.659 m to J19. The
[stock rider](docs/breakwater-docks/qa/e03-mid-stock.json) passed 26/48
strict trials. All 30 stops held and no wheel rays missed; all 103 floor
flags still swept to this road within 1.688 mm. The section remains
capped and is not Android-tested. E03 West repeated its geometry pass.

```sh
E03_NATIVE_FOOTPRINT=/tmp/e03-mid.json godot --headless --disable-render-loop \
  --fixed-fps 60 --path . -s tests/e03_central_recovered_gate.gd -- --mid
/usr/bin/python3 tools/breakwater_qa/e03_west_footprint.py \
  /tmp/e03-mid.json docs/breakwater-docks/R7.1 --mid
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74E03MidClosedQA.tscn \
  e03_central_center_at e03_central_right_at E03CentralCarriageway/Collision \
  e03_central_terminal_guard 89.5 123.25 3.5 --unbraked-hold
```

### E03 Central (separate fixture)

The capped E03 section adds 36.25 m of 7 m-wide hard carriageway with a south footway and a narrower north maintenance shoulder. It does not connect to the combined preview or open either protected crossing.

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 --script res://tests/e03_central_recovered_gate.gd
python3 tools/breakwater_qa/e03_central_recovered_survey.py # GDAL/OGR Python bindings
```

The [native gate result](docs/breakwater-docks/qa/e03-central-native.json) records 31,039 passing assertions. That count covers geometry, not riding.

The [stock-rider run](docs/breakwater-docks/qa/e03-central-stock-ride.json) passed 29/48 strict trials. All 18 commanded stops and all 12 unbraked barrier stops passed, with no wheel-ray misses. The 139 ground-state flags still hit the same pavement in an independent capsule sweep (up to 1.219 mm travel). The strict rider gate failed; keep E03 capped. Android testing is still outstanding.

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  --script res://tests/breakwater_r74_e02_native_ride.gd -- \
  res://examples/breakwater_r74/BreakwaterR74E03CentralRecoveredQA.tscn \
  e03_central_center_at e03_central_right_at E03CentralCarriageway/Collision \
  e03_central_terminal_guard 140.25 176.5 3.5 --unbraked-hold
```

### E03 east approach toward J17 (separate fixture)

The [capped approach](examples/breakwater_r74/E03_J17_APPROACH_QA.md) adds 24.5 m of hard road and preserves the pedestrian reserve. It is not a shortcut through the J20 hold or a connection to J17. Its 22,189 native geometry checks passed; the stock rider passed 15/30 strict trials, so it stays capped. The remaining J17 throat needs a coordinated E02/E03 design, including the E02 held interval s33.063–49.063 and E03 terminal hold s258.217–266.217.

#### J17 junction preflight

Run `python3 tools/breakwater_qa/j17_preflight.py` with GDAL/OGR. The two
nominal work envelopes overlap by 153.245 m². Their union also overlaps
ACC-B22 and W6-B22, so two independently cut full-width road sections are
not a valid design for the throat. Use one formation owner, preserve both
links and check RT15, which is only 0.607 m from this planning envelope.
The current held pavement stops 34.967 m short of the E03 hold and
2.937 m short of the E02 hold on its higher-chainage side. No lower-side
E02 pavement is recorded. These are survey-screen results, not swept-path,
kerb, drainage, collision or opening approval.

#### Experimental E03 contact diagnostic (not a fix)

The same-body, millimetre-scale helper already in the rider can be tested
without enabling it in either scene. Repeat the stock commands above for
E03 Central and in the J17 approach notes, prefixing the Godot command
with `E03_CONTACT_QA=1`. This switch exists only in the QA harnesses and
only accepts these two fixtures. Stock remains the default.

It reduced grounded-state drops from 139 to 1 on Central, and from 108 to
2 on the east approach. Neither passed the strict acceptance gate. Two
residual events occur during the lower-end barrier stops; another is
mid-run near E03 s210.256. All still detected the same road in the capsule
sweep. The existing eight ollie comparisons and one genuine drop
comparison remained trace-identical with the helper enabled in their
separate negative-control gate. No production rider, floors, barriers,
or default scene were changed. See the [A/B results](docs/breakwater-docks/qa/e03-rolling-contact-ab.json).

#### J17 shared-formation candidate

The [second plan screen](docs/breakwater-docks/qa/j17-single-owner-plan.json)
uses flat ends at both source holds and merges E02 and E03 before cutting
the pedestrian reserves out of the shoulders. It retains a single
connected works polygon and the full 7.3 m / 7.0 m nominal carriageways.
The road core clears both buffered pedestrian links by 0.343 m, and
clears the buffered RT15 envelope by 3.057 m. The pedestrian-side margin
is too narrow for a separate full footway between the road and the two
reserved links: design the edge and grade to meet those existing links
rather than drawing a second footway over them.

```sh
python3 tools/breakwater_qa/j17_single_owner_screen.py --verify --sketch /tmp/j17-plan.geojson
```

The optional sketch uses game-local X/Z metres. The next gate is a
dimensioned kerb return and swept-path trial inside this plan envelope,
followed by a shared grade/collision fixture with the original holds
intact. This is not a new road mesh, junction opening, or real-road approval.

#### E03 residual witness

The follow-up rerun reproduced all three frames. Both terminal flags
occur on tick 58, precisely when the stock body records its first hit
against the lower terminal wall (two slide hits apiece). A downward
3 mm sweep still hits the same pavement, at 1.008 mm on Central and
1.055 mm on the east approach. Treat these as simultaneous wall/floor
contacts; don't widen the mid-road snap to address them.

The east coast flag at s210.256 on tick 91 has no wall or terminal hit.
Its capsule misses a 3 mm query but finds the same road in a 6 mm query
(3.000000026 mm reported translation). This isolates a sweep-boundary
case, not a hole in the road or proof that extending snap is safe.

To reproduce, run the two existing E03 commands with `E03_CONTACT_QA=1`.
In the emitted `CLOSED_SURVEYED_NATIVE_RIDE` JSON inspect `floor_losses`,
`guard_tick`, `side_trace` and `loss_trace` for the three flagged trials.
Keep both strict gates failing until an actual fix passes; no changes
were made to the helper, guard, playback rules or default game.

#### J17 kerb and low-speed turn screen

The 2 m, 4 m and 6 m nominal plan fillets all retain the source-width
carriageways and fit a 150 mm kerb ribbon. The tightest kerb-to-buffered
B22 path margin is 0.193 m; no extra path fits there. Use the 2 m plan
fillet for the first grade prototype: it is the smallest tested addition
(1.2382 m²) and already accommodates centred service-van and rigid-freight turn
witnesses between E03 west and E02 south, in either direction.

The E02 north turns need tangency beyond a terminal hold, for both the
5 m service-van and 8 m rigid-freight proxies. This rejects those paths,
not every possible truck manoeuvre. Keep freight unapproved; assess a
different axle path or revise the junction's freight role before moving
any protected boundary. The model uses padded body rectangles and
virtual straight leads, not verified lanes, wheel tracks, or swept paths
through an actual 3D approach. E02 through movements were not part of the
branch-turn trial.

```sh
/usr/bin/python3 tools/breakwater_qa/j17_turn_screen.py \
  --verify docs/breakwater-docks/qa/j17-turn-screen.json
```

Next test a single graded surface with the 2 m plan fillet and fixed
portal elevations, then add physical caps and native grade, weld, wheel
support and barrier tests. Do not open the junction or any adjoining route.

#### J17 closed grade fixture

`examples/breakwater_r74/j17_qa/ClosedJ17GradeQA.tscn` builds one continuous
asphalt mesh and matching collision directly from the 2 m plan fillet.
It uses three surveyed centreline portal heights and one plane (0.592%
fall), plus three physical temporary hold caps. It owns no live terrain
or routes. The plane matches the three centre datums, not the road's
end crossfall or tangent gradients; the kerb ribbon remains plan-only.

Native Godot 4.8 checks: 14,066 inside floor hits, 10,369 outside-floor
exclusions, 51 cap rays and 51 capsule sweeps, all passing. Maximum floor
height error was 0.059 mm; triangle area matched the generated outline
within 0.001 m². Two runs emitted identical results.

```sh
/usr/bin/python3 tools/breakwater_qa/j17_grade_fixture.py --verify
godot --headless --disable-render-loop --path . -s tests/breakwater_r74_j17_grade.gd
```

This fixture is not a playable road. Next compare the crossfall/grade at
each portal against its source profile, build a graded kerb/transition
inside the fixed reserves, and test wheel contact on isolated approaches.
Freight remains unapproved and every hold stays in place.

#### J17 portal weld screen

Do not join the planar QA pad directly to E02 or E03. Evaluating the same
Hermite centreline, linear heights and eased 2% crown as the approach
generators shows the plane is 49–92 mm above the crowned road edges.
The north portal also misses the authored E02 cross-section by up to
48.55 mm in plan, despite agreeing at the surveyed centre height.

The height-only screen reproduced that mismatch and screened four
additive and five normalized crown blends at 21,958 interior points
each. Normalizing overlapping influence helped, but the best tested
candidate (5 m normalized blend) still peaks at 4.37%, above the 4%
prototype screen. No transition, kerb, or road opening was installed.
The evidence records the coordinates of each steepest sample.

```sh
/usr/bin/python3 tools/breakwater_qa/j17_portal_fit.py --verify
```

Next align the north portal with the authored Hermite cross-section and
re-run the core/work/reserve/swept-path checks. Use exact portal heights
and gradients as constraints in a single interior solve and inspect
the recorded steep spots; do not weld the existing plane or relax the
threshold based on these trials alone.


#### J17 aligned north plan candidate

The north cross-section now follows the authored E02 Hermite frame at the
same chainage (s49.063). Centre moves 6.97 mm and the terminal turns
0.730 degrees. The alignment feathers into the last 2 m; the south and
west terminal frames are unchanged. The full 7.3 m north width is
retained and the plan remains cut at the hold. Godot independently
matched 81 points within 0.075 mm. The 2 m kerb fillet
still clears the buffered B22 paths by at least 0.193 m.

Repeat of the turn screen: south↔west van and rigid body proxies fit
in plan with virtual leads, while both north↔west movements fail their
centred tangency screen. Neither result approves traffic or a route.
All nine old height methods remain rejected on the aligned plan; the
best reaches 4.71% versus the 4% diagnostic limit. Keep the existing
Godot pad unchanged and use this candidate for a single constrained
grade solve, not an additive crown blend.

```sh
/usr/bin/python3 tools/breakwater_qa/j17_north_alignment.py --verify --sketch /tmp/j17-aligned.geojson
godot --headless --editor --import --path . --quit
godot --headless --disable-render-loop --path . -s tests/breakwater_r74_j17_north_alignment.gd
```

#### J17 constrained grade experiment

A single analytic field reproduced all three portal crowns and inward
gradients, then fitted the interior with smooth basis functions that
vanish to first order at the portal faces. The cheaper interior-only
fit appeared to pass its optimisation grid but still hit 4.42% on an
independent dense grid. Adding edge constraints made the failure explicit:
the final field reached 4.62% on the dense interior check, above the
unchanged 4% prototype cutoff. Neither candidate was installed.

A straight in-pad chord between fixed north and west portal heights
implies at least 2.286% somewhere along that chord. That is a lower
bound, not a proof that a 4% solution exists or is impossible. The
global basis is not a good candidate for further tuning without a
different treatment of the northwest corner. Next try a locally
refined constrained surface or move on to other held-road work; keep
the same portal data, alignment, test threshold and caps.

```sh
OPENBLAS_NUM_THREADS=1 /usr/bin/python3 tools/breakwater_qa/j17_grade_solve.py --verify
```

The recorded comparison used NumPy 2.2.4 and SciPy 1.15.3 (HiGHS).
An optional `--interior-only` run illustrates why the boundary checks
are needed. This was an analytic test only; no changes to the Godot pad.
