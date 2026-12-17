# Breakwater Docks R6 — integrated construction baseline

R6 supersedes R5 coordinates and review counts. R4/R3.1 architecture and street schedules remain design references, but R6 JSON controls footprints and entrances. This is a game environment planning package, not a construction approval, verified building compliance, finished asset set or tested Godot map. The underlying port road/building arrangement remains unchanged.

## 1. Walkability and access hierarchy
- One 2D-connected circulation footprint network combines pedestrian paths and low-speed shared skate connectors. Distinguish public, staff-only, service and stunt-only movement; do not interpret a geometric connection as unrestricted public permission. Use 2m clear footway target, wider shared promenades as already dimensioned. Maintain separation of active freight and ordinary circulation. Mark actual boundaries with fencing/planting/doors, not unmotivated invisible walls. Gate, staff parking, visitor and accessible parking now have explicit link reservations. The weighbridge office B10 has an east-facing staff entry and reserved cross-road continuation; confirm no interference with actual weigh-in and turning.
- Door schedules: all 27 building entrance corridors touch the circulation network; 15 new connectors, B10 corrected. Ground ACC-B05 and roof H05 are distinct levels. ACC-B11/12 cross Y06 marine utility apron as staff-only protected strip; prove plant and fire access before building. Door thresholds, accessible gradients/crossfalls, sight lines and dropped kerbs remain physical gates. Model stair routes and wheelchair-accessible equivalents to public destinations; do not label extreme bowl floors, roof stunt surfaces or skate descents as universally accessible.
- Public access routes and shared low-speed connector surfaces are not trick lines. Provide a flat alternative at every major obstacle, no forced gaps, no forced loop, no mandatory roof entry. Skater can pass all districts at ground level. Route topology and accessibility must be verified at actual ground elevation in Godot; old R5 proximity percentages are not proof.
- Crossings: current register r6_crossing_design records each actual centreline segment inside carriageway polygon, including entry/exit, road IDs and exposure distance. Use straight near-perpendicular crossings with paired transitions, appropriate tactile paving, clear sightlines and no trick landing. Complex crossings require redesign; especially J6-SOUTH-N03-N08 where three current routes should use one protected crossing outside the junction swept envelope. No animated traffic until separation and testing. The 2D route does not authorize construction of an unreviewed crossing.

## 2. Ship grade and access
- Two guarded 4m nominal access approaches. Each ground landing has 3m level length, followed by seven 6m runs rising 0.5m each and six intermediate 1.5m landings (42m sloped run, 9m intermediate level run, 54m longitudinal reservation) plus 5.5m top connection to gangway. 3.5m deck datum. The slope is a concept; verify accessibility, handrails, landings, actual free width, crossfall and maritime interface. Static hull only. Ground return shifted inland; measured overlap with raised ramp strip is zero. Shared landing overlaps at grade zero are intentional. Full longitudinal west deck passage x=-29.5..-25.5 kept free; 9 deck stunt reservations on opposite side, conditional on hull taper, hatch/machinery and stern accommodation. Forecastle and aft structure get functional fittings; select subset of stunts if space demands. No compulsory water crossing or jump. Spawn at quay and ship; water bail and safe return. Do not mark ship accessible until actual 3D passage and graded connections tested.

## 3. Architecture-integrated skate assembly library
R6 JSON architectural_stunt_reservations records actual oriented footprint, swept *planning* envelope (approach + feature + recovery), access link, size, type and host context. Each has a clear 2D reservation against buildings, active yards, roads, major attractions and circulation footprints. This is not a simulated swept volume. Access link must reach the correct end of the obstacle, be rollable and not blocked by another feature; validate before building. If the ideal wall attachment cannot be achieved, build as a retaining/landscape element or defer, never place a floating ramp on cladding.

| Family | Typical assembly and realism | Gameplay gate |
|---|---|---|
| Low bank | 0.55m rise over ~3m, eased toe/crest, cast apron or plaza plinth | Seamless approach and roll-out; test low-speed and overshoot |
| Quarter/wall transition | circular/curved toe, nominal 1.2m radius; lower lips for street features; true 90° on major vert | Tangency, contact, safe re-entry, no sharp 90° kink |
| Manual/ledge | Cast retaining/planter seat cap or steel-capped raised dock edge | Predictable ledge contact and grind, flat pass-through |
| Rail | Low steel section, supports clear of board, visible attachment | Grind and bail paths, no collider mismatch |
| Hip/roller | Tangent-continuous terrain and concrete transitions | Pump, carve and exit from multiple headings |
| Low transfer | Matched launch and landing, adjacent rollable bypass | Actual ballistic landing; drop if speed/clearance insufficient |
| Pocket bowl | Rounded 1.2m shallow basin, open throat and second rolling exit | Remove ground collider over opening, drain detail flush, exit at low speed |

Low-speed small spot reservations are for ~2–3m/s initial prototypes, not arbitrary speed limits. A 3–4m approach or recovery is insufficient for many faster lines; expand or defer after measured contact, braking, rider recovery and camera checks. Never shrink signature stunts to hit a count. For each integrated feature: make host plan/elevation/section, structural backing or independent foundation, joinery, trim/edge treatment, drainage/lighting, surface UV and collision mesh, and a distinct valid line before dressing.

### Explicit host relationships
- B02 administration: T01 architectural bank and T03 planter/seat manual; maintain public entrance and accessible walkway.
- B03 welfare: T04 landscaped terrace bank, avoid occupied entrance and seating.
- B18 marine workshop: RT05 independent side hip away from active workshop doors.
- B19 distribution: RT09 frontage bank only in separated retired section, never working apron.
- B20 cargo annex: RT10 small wall-quarter concept; currently near facade, actual attachment/retaining backing needs design.
- B21 canteen: RT13 landscaped pocket/bank with separate footway; retain occupied staff space.
- H06/B13 retired frontage: the narrow 39×8m strip is best used as parallel low ledge/bank/optional micro-transfer, not a large launch across an active road. Model facade, dock edge, coping and access as one assembly.
- H03D former graving dock: retain stepped masonry, dry floor and caisson detailing; integrate smooth concave pockets and hips, separate two rolling exits. No live repair activity in skate basin.
- H05/B05 rooftop: only separately supported converted portion, not an ordinary pitched cladding roof. Dedicated access lift/stairs, independent internal switchback skate descent concept (three ~25m runs for 10m drop, level turns), protected edges. Fit actual volumes and clearance before construction. Other roofs remain conditional; no roof-by-default.

## 4. Major attractions — retain eight headline destinations
Preserve A15 15m drop/137m legacy profile; no shortening to fit. H01 giant quarter 10m radius plus 2m vertical, 18m riding width, 28m approach, dedicated recovery. H02 8m vert halfpipe, R6.5 + 1.5m vert, 12m flat, 24m width, 3m decks. H03 6m deep/2m shallow, open spherical end R5 and two exits; H03D is linked dry-dock branch. H07 container canyon up to 5.2m, ground line and optional transfers, independent rolling exits. H08 8m variable-radius loop, 28m approach, separate recovery/bypass; isolated until inversion validated. H04 freighter and H05 rooftop as above. H06 loading architecture. A15/H01 are one headline family; H03/H03D one family. No forced teleport or speed injection. Keep exact legacy regression scenes available.

Physics gates: existing controller's floor classification cannot simply be set to 180°. Test tangent/contact normal, local gravity/velocity transport, unilateral support and natural release, re-entry, bails, coping, ragdoll/camera and return. Use isolated fixtures before enabling vertical/inverted features; route bypass must remain playable if loop/roof/ship temporarily disabled. At 15m drop ideal energy speed ~17.2m/s (no friction); validate actual runout/braking envelope at gameplay speeds, not just drawn bounds. Test all speed ranges, wrong-side approaches, slow exits and failed jumps. Major landing is not an access corridor.

## 5. Base-port detail and missing specifications
- Preserve R3.1 individual architecture schedule and R4 engineering rules. Build actual pitched/mono-pitch/heritage assemblies; recessed openings, realistic column grid, door widths/heights matched to activity, glazing, structural bracing, flashing, rainwater outlets, cladding seams, occupied-looking interiors. No solid box interior where access is offered. Separate live warehouse operations from converted skating.
- Terrain levels: develop a longitudinal/crossfall survey at every road, ramp, junction, loading apron, path, threshold and ship landing. Drainage catchments and outfalls follow actual grades. Model flush gullies and covers, roof drainage, oil-separator/SuDS concept where appropriate. Keep visible and collision surfaces consistent. Road marking diagrams, kerb units, bus stop (if retained) and lighting follow current verified applicable guidance, not generic decoration. No claim of full standards compliance from supplied source register.
- Parking: verify actual bay widths/aisles, vehicle swept paths, accessible transfer, HGV forward egress and protected staff walking. Street light columns/yard masts and furniture sit outside path clear zones, skate approach/recovery and HGV envelopes. R6 relocation audit gives candidate replacements or holds; validate photometry and actual asset footprints before instantiation. Bins: each compound needs actual screened collection access or staff bin-cart route to service-side pickup; do not drive refuse trucks through public paths. Reuse existing asset models/masters; preserve correct licenses and attribution. Vary materials and construction era in context, not random scatter.
- Add route signage at decision points, entrance/exit identification, landmark silhouettes, muted building numbering, shelter and benches clear of routes, coherent day/night state, local audio (workshop, quay, wind), background operation only where safe. Do not simulate moving freight until collision and segregation validated. Exterior scenery beyond map gives continuity without fake accessible doors.
- Exact missing deliverables: terrain spot-level/grade table; road junction detail and swept-path drawings; final door/escape/access schedules and structural frame/roof/deck sections; parking/collection and utility routing; lighting coverage; per-stunt parametric mesh + approach/landing plan; actual camera/board and collision tests; licensed asset ledger; Godot scene/LOD partition and Android measurements. R6 does not replace those.

## 6. Definition of done for Coda
1. Build a coherent base port with skate overlay disabled; inspect every building and path from ground and overhead. Validate footprint, terrain levels, road edges, service and emergency access; preserve actual grade-zero crossings and separate elevated access.
2. Make route graph from real geometry and navigation/contact probes, not declared hubs alone. Prove all public entries, exits, parking and accessible public destinations connected without jumps, unexplained stairs or crossing live HGV sweep. Test restricted/staff-only boundaries separately. Include no dead ends except deliberate destination with return.
3. Build hero fixtures in isolation, then assemble architectural stunts using R6 reservations and host relationships. Verify full geometry fits, supports sensible approach orientation, camera, momentum, landing and physical exits. Any unresolved or deferred candidate stays hidden/closed. Retain at least the eight headline destinations as design targets, subject to physical gates. Do not use count as acceptance.
4. Run beginner, intermediate and advanced manual/auto trick circuits, both directions where intended, 10-minute free exploration without forced resets, wrong landings and safe bails. Validate actual route accessibility and time/distance to usable stunts, not straight-line proximity. Run board-height screenshots at all approaches/landings and day/night views; fix collisions, floating props, rendering seams and bad signs.
5. Benchmark target Galaxy A15 5G (720p 30/60 target according to performance) plus optional 1440p settings; measured frame-time, thermal/long session and peak RAM, not estimated FPS. Keep high-quality masters; use culling, instancing, LOD and texture streaming/scaling. No APK or playable completion claim until actual tests and logs exist.

## Current R6 planning audit
{
  "new_door_connectors": 15,
  "entrance_endpoint_results": {
    "added connector": 15,
    "existing connected endpoint": 12
  },
  "ground_walk_shared_components": 1,
  "disconnected_footway_ids": [],
  "road_exposure_intervals": 62,
  "complex_intervals": 9,
  "dimensioned_ground_stunt_envelopes": 79,
  "building_frontage_context_reservations": 7,
  "hero_subfeatures": 15,
  "conditional_roof_features": 10,
  "ship_deck_reservations": 9,
  "ground_candidates_deferred": 29,
  "ground_route_hard_overlaps": [],
  "ground_route_vs_ship_ramp_overlaps_including_landings": [
    {
      "route": "K3-20",
      "ramp": "G03",
      "area_m2": 5.46
    },
    {
      "route": "K3-24",
      "ramp": "G04",
      "area_m2": 11.28
    },
    {
      "route": "K3-25",
      "ramp": "G04",
      "area_m2": 10.76
    },
    {
      "route": "K3-26",
      "ramp": "G04",
      "area_m2": 11.28
    },
    {
      "route": "K3-27",
      "ramp": "G03",
      "area_m2": 11.34
    }
  ],
  "ground_route_vs_raised_ship_approach_m2": 0.0,
  "ship_fixture_passage_overlap_m2": 0.0,
  "ship_grade_runs": [
    [
      0,
      0
    ],
    [
      3,
      0
    ],
    [
      9,
      0.5
    ],
    [
      10.5,
      0.5
    ],
    [
      16.5,
      1.0
    ],
    [
      18.0,
      1.0
    ],
    [
      24.0,
      1.5
    ],
    [
      25.5,
      1.5
    ],
    [
      31.5,
      2.0
    ],
    [
      33.0,
      2.0
    ],
    [
      39.0,
      2.5
    ],
    [
      40.5,
      2.5
    ],
    [
      46.5,
      3.0
    ],
    [
      48.0,
      3.0
    ],
    [
      54.0,
      3.5
    ]
  ],
  "note": "2D concept checks; no claim of accessibility, structural compliance or gameplay. Road crossing treatments need actual geometry and swept paths. Some access is conditional.",
  "furniture_relocated": [
    {
      "id": "L-N02-06",
      "from": [
        -144.86,
        143.09
      ],
      "to": [
        -147.458,
        144.59
      ]
    },
    {
      "id": "L-N02-07",
      "from": [
        -114.44,
        154.31
      ],
      "to": [
        -113.44,
        152.578
      ]
    },
    {
      "id": "L-N02-13",
      "from": [
        65.52,
        144.59
      ],
      "to": [
        65.52,
        142.59
      ]
    },
    {
      "id": "L-N03-11",
      "from": [
        -166.81,
        330.39
      ],
      "to": [
        -168.542,
        329.39
      ]
    },
    {
      "id": "L-N05-04",
      "from": [
        -232.28,
        -39.16
      ],
      "to": [
        -231.78,
        -38.294
      ]
    },
    {
      "id": "L-N06-02",
      "from": [
        -287.14,
        125.69
      ],
      "to": [
        -283.676,
        127.69
      ]
    },
    {
      "id": "L-N06-04",
      "from": [
        -227.46,
        126.88
      ],
      "to": [
        -226.594,
        127.38
      ]
    },
    {
      "id": "L-N06-06",
      "from": [
        -167.32,
        126.0
      ],
      "to": [
        -166.32,
        127.732
      ]
    },
    {
      "id": "L-N08-06",
      "from": [
        -144.4,
        313.8
      ],
      "to": [
        -142.4,
        313.8
      ]
    },
    {
      "id": "FL03",
      "from": [
        -225,
        248
      ],
      "to": [
        -223.268,
        247.0
      ]
    },
    {
      "id": "PROP03",
      "from": [
        -204,
        -61
      ],
      "to": [
        -203.134,
        -60.5
      ]
    },
    {
      "id": "PROP04",
      "from": [
        -159,
        -39
      ],
      "to": [
        -159.0,
        -36.0
      ]
    },
    {
      "id": "PROP06",
      "from": [
        -241,
        99
      ],
      "to": [
        -242.732,
        100.0
      ]
    },
    {
      "id": "L4-02",
      "from": [
        -394,
        -32
      ],
      "to": [
        -392.0,
        -32.0
      ]
    },
    {
      "id": "L4-08",
      "from": [
        -374,
        196
      ],
      "to": [
        -373.0,
        197.732
      ]
    },
    {
      "id": "L4-09",
      "from": [
        -373,
        235
      ],
      "to": [
        -372.0,
        235.0
      ]
    },
    {
      "id": "L4-10",
      "from": [
        -373,
        270
      ],
      "to": [
        -372.0,
        270.0
      ]
    }
  ],
  "furniture_held": [
    "L-N05-06"
  ],
  "waste_collection_register": [
    {
      "id": "WST01",
      "nearest_road_edge_m": 39.75,
      "road_overlap_m2": 0.0,
      "mode": "staff bin-cart transfer to service collection point; do not drive HGV through pedestrian zone",
      "requirements": "screened enclosure; gate outward clear of access; hardstanding; drain and washdown where appropriate; separated from skate circulation; final pick-up bay and vehicle sweep required"
    },
    {
      "id": "WST02",
      "nearest_road_edge_m": 12.71,
      "road_overlap_m2": 0.0,
      "mode": "service-side collection, subject to actual truck swept path or bin-cart transfer",
      "requirements": "screened enclosure; gate outward clear of access; hardstanding; drain and washdown where appropriate; separated from skate circulation; final pick-up bay and vehicle sweep required"
    },
    {
      "id": "WST03",
      "nearest_road_edge_m": 13.28,
      "road_overlap_m2": 0.0,
      "mode": "service-side collection, subject to actual truck swept path or bin-cart transfer",
      "requirements": "screened enclosure; gate outward clear of access; hardstanding; drain and washdown where appropriate; separated from skate circulation; final pick-up bay and vehicle sweep required"
    },
    {
      "id": "WST04",
      "nearest_road_edge_m": 20.5,
      "road_overlap_m2": 0.0,
      "mode": "staff bin-cart transfer to service collection point; do not drive HGV through pedestrian zone",
      "requirements": "screened enclosure; gate outward clear of access; hardstanding; drain and washdown where appropriate; separated from skate circulation; final pick-up bay and vehicle sweep required"
    },
    {
      "id": "WST05",
      "nearest_road_edge_m": 2.52,
      "road_overlap_m2": 0.0,
      "mode": "service-side collection, subject to actual truck swept path or bin-cart transfer",
      "requirements": "screened enclosure; gate outward clear of access; hardstanding; drain and washdown where appropriate; separated from skate circulation; final pick-up bay and vehicle sweep required"
    },
    {
      "id": "WST06",
      "nearest_road_edge_m": 7.04,
      "road_overlap_m2": 0.0,
      "mode": "service-side collection, subject to actual truck swept path or bin-cart transfer",
      "requirements": "screened enclosure; gate outward clear of access; hardstanding; drain and washdown where appropriate; separated from skate circulation; final pick-up bay and vehicle sweep required"
    },
    {
      "id": "WST07",
      "nearest_road_edge_m": 27.59,
      "road_overlap_m2": 0.0,
      "mode": "staff bin-cart transfer to service collection point; do not drive HGV through pedestrian zone",
      "requirements": "screened enclosure; gate outward clear of access; hardstanding; drain and washdown where appropriate; separated from skate circulation; final pick-up bay and vehicle sweep required"
    },
    {
      "id": "WST08",
      "nearest_road_edge_m": 36.51,
      "road_overlap_m2": 0.0,
      "mode": "staff bin-cart transfer to service collection point; do not drive HGV through pedestrian zone",
      "requirements": "screened enclosure; gate outward clear of access; hardstanding; drain and washdown where appropriate; separated from skate circulation; final pick-up bay and vehicle sweep required"
    },
    {
      "id": "WST09",
      "nearest_road_edge_m": 23.14,
      "road_overlap_m2": 0.0,
      "mode": "staff bin-cart transfer to service collection point; do not drive HGV through pedestrian zone",
      "requirements": "screened enclosure; gate outward clear of access; hardstanding; drain and washdown where appropriate; separated from skate circulation; final pick-up bay and vehicle sweep required"
    },
    {
      "id": "WST10",
      "nearest_road_edge_m": 33.41,
      "road_overlap_m2": 0.0,
      "mode": "staff bin-cart transfer to service collection point; do not drive HGV through pedestrian zone",
      "requirements": "screened enclosure; gate outward clear of access; hardstanding; drain and washdown where appropriate; separated from skate circulation; final pick-up bay and vehicle sweep required"
    },
    {
      "id": "WST11",
      "nearest_road_edge_m": 18.71,
      "road_overlap_m2": 0.0,
      "mode": "staff bin-cart transfer to service collection point; do not drive HGV through pedestrian zone",
      "requirements": "screened enclosure; gate outward clear of access; hardstanding; drain and washdown where appropriate; separated from skate circulation; final pick-up bay and vehicle sweep required"
    },
    {
      "id": "WST12",
      "nearest_road_edge_m": 6.48,
      "road_overlap_m2": 0.0,
      "mode": "service-side collection, subject to actual truck swept path or bin-cart transfer",
      "requirements": "screened enclosure; gate outward clear of access; hardstanding; drain and washdown where appropriate; separated from skate circulation; final pick-up bay and vehicle sweep required"
    },
    {
      "id": "WST13",
      "nearest_road_edge_m": 14.0,
      "road_overlap_m2": 0.0,
      "mode": "service-side collection, subject to actual truck swept path or bin-cart transfer",
      "requirements": "screened enclosure; gate outward clear of access; hardstanding; drain and washdown where appropriate; separated from skate circulation; final pick-up bay and vehicle sweep required"
    },
    {
      "id": "WST14",
      "nearest_road_edge_m": 6.16,
      "road_overlap_m2": 0.0,
      "mode": "service-side collection, subject to actual truck swept path or bin-cart transfer",
      "requirements": "screened enclosure; gate outward clear of access; hardstanding; drain and washdown where appropriate; separated from skate circulation; final pick-up bay and vehicle sweep required"
    },
    {
      "id": "WST15",
      "nearest_road_edge_m": 0.03,
      "road_overlap_m2": 0.0,
      "mode": "service-side collection, subject to actual truck swept path or bin-cart transfer",
      "requirements": "screened enclosure; gate outward clear of access; hardstanding; drain and washdown where appropriate; separated from skate circulation; final pick-up bay and vehicle sweep required"
    },
    {
      "id": "WST16",
      "nearest_road_edge_m": 9.98,
      "road_overlap_m2": 0.0,
      "mode": "service-side collection, subject to actual truck swept path or bin-cart transfer",
      "requirements": "screened enclosure; gate outward clear of access; hardstanding; drain and washdown where appropriate; separated from skate circulation; final pick-up bay and vehicle sweep required"
    },
    {
      "id": "WST17",
      "nearest_road_edge_m": 27.37,
      "road_overlap_m2": 0.0,
      "mode": "staff bin-cart transfer to service collection point; do not drive HGV through pedestrian zone",
      "requirements": "screened enclosure; gate outward clear of access; hardstanding; drain and washdown where appropriate; separated from skate circulation; final pick-up bay and vehicle sweep required"
    },
    {
      "id": "WST18",
      "nearest_road_edge_m": 35.08,
      "road_overlap_m2": 0.0,
      "mode": "staff bin-cart transfer to service collection point; do not drive HGV through pedestrian zone",
      "requirements": "screened enclosure; gate outward clear of access; hardstanding; drain and washdown where appropriate; separated from skate circulation; final pick-up bay and vehicle sweep required"
    }
  ],
  "pedestrian_grade_separation_exceptions": [
    {
      "route": "ACC-B05",
      "host": "H05",
      "reason": "Ground level vs rooftop reservation; verify actual vertical separation."
    },
    {
      "route": "ACC-B11",
      "host": "Y06",
      "reason": "Restricted staff entrance through plant apron; isolate protected walking strip."
    },
    {
      "route": "ACC-B12",
      "host": "Y06",
      "reason": "Restricted staff entrance through plant apron; isolate protected walking strip."
    }
  ],
  "base_road_and_building_coordinates_unchanged": true,
  "stunt_access_link_other_envelope_conflicts": []
}
