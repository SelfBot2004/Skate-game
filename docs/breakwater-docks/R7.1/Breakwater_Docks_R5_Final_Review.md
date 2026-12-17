# R5 — final planning and gameplay review

R4 infrastructure is preserved unchanged. Review the port-first base and skate overlay independently. This is a design handover, not Godot implementation or real-world compliance. Eight headline attractions; A15 and H03D are linked subareas.

## Major stunt design
- **Original 15 m mega-ramp — relocated concept (A15)**: {"role": "mega air", "profile": "preserve 137m legacy longitudinal geometry; 15m high, 22m riding width", "approach": "elevated deck and ground alternative", "recovery": "65m end portion of original profile; confirm actual stop envelope", "difficulty": "advanced", "acceptance": "real airborne kicker landing; no invisible walls or forced launch"}
- **Mega air / giant quarter (H01)**: {"role": "mega quarter", "height_m": 12, "transition_radius_m": 10, "vert_extension_m": 2, "riding_width_m": 18, "approach_m": 28, "recovery": "same transition, side exit and separate flat apron", "difficulty": "advanced"}
- **Mega vert halfpipe (H02)**: {"role": "mega halfpipe", "height_m": 8, "transition_radius_m": 6.5, "vert_extension_m": 1.5, "flat_bottom_m": 12, "riding_width_m": 24, "deck_depth_m": 3, "recovery": "both ends plus side access bank", "difficulty": "intermediate/advanced"}
- **Spherical deep bowl (H03)**: {"role": "deep spherical bowl", "depth_m": 6, "shallow_depth_m": 2, "pocket_radius_m": 5, "shape": "open rounded end pocket, no compulsory inversion", "recovery": "two side roll-outs; separate shallow line", "difficulty": "intermediate/advanced"}
- **Retired graving dock flow basin (H03D)**: {"role": "graving dock branch", "depth_m": 6, "transition_radius_m": 4, "shape": "long dry floor, hips, terraced banks, opposing quarter transitions", "recovery": "two independently connected rolling exits, protect original masonry edges", "difficulty": "mixed"}
- **Warehouse rooftop circuit (H05)**: {"role": "rooftop flow", "host": "B05", "height_m": 10, "shape": "low quarters, manual pads, banked turns; no forced gap", "recovery": "guarded access/return ramps on independently surveyed exterior", "difficulty": "intermediate"}
- **Retired transit annex loading line (H06)**: {"role": "loading transfer", "host": "B13", "height_m": 1.2, "shape": "low ledge, bank, optional gap; practice strip not active loading", "recovery": "continuous low-speed bypass; entrance separation", "difficulty": "beginner/intermediate"}
- **Container canyon (H07)**: {"role": "container canyon", "shape": "two heights, banks, ledges, optional gap, ground line", "max_playable_deck_height_m": 5.2, "recovery": "perimeter return and two ramped exits", "difficulty": "mixed"}
- **Experimental loop (H08)**: {"role": "experimental loop", "height_m": 8, "shape": "variable-radius continuous loop; separate fixture before integration", "approach_m": 28, "recovery": "straight recovery and physically separate bypass", "difficulty": "experimental; locked out until physics passes"}
- **Moored coastal cargo freighter (H04)**: {"role": "cargo freighter", "shape": "static 110×20m hull, deck-height 3.5m; continuous protected side passage", "recovery": "two shore connections, no water jump; ship recovery volumes", "difficulty": "mixed"}

## Spatial QA
```json
{
  "headline_attractions": 8,
  "hero_reservations": 9,
  "ground_route_count": 43,
  "route_graph_components": [
    [
      "basin",
      "bowl",
      "bowl_entry",
      "campus",
      "canyon",
      "cross",
      "drydock",
      "east_c",
      "east_n",
      "east_s",
      "engineering",
      "gate",
      "loading",
      "loop",
      "mega",
      "quarter_entry",
      "quay_c",
      "quay_n",
      "quay_s",
      "ship_in",
      "ship_out",
      "south",
      "south_quay",
      "vert",
      "vert_entry",
      "warehouse",
      "welfare",
      "west",
      "west_mid",
      "west_north",
      "west_south"
    ]
  ],
  "route_blocked_overlaps": [],
  "hero_infrastructure_overlaps": [],
  "relocated_anchor_ids": [
    "T21",
    "T23",
    "T25",
    "T28",
    "T29",
    "T30",
    "T31",
    "T40",
    "T47",
    "T48",
    "T49",
    "T50",
    "T55",
    "T56",
    "FT07",
    "FT15",
    "FT17",
    "RT04",
    "RT06",
    "RT18",
    "RT23",
    "RT24",
    "CV03",
    "CV09",
    "CV11",
    "CV14",
    "CV16",
    "CV24",
    "CV25",
    "CV28",
    "CV29"
  ],
  "deferred_anchor_ids": [
    "T26",
    "T51",
    "RT20"
  ],
  "ground_route_sample_count": 486,
  "route_proximity_within_40m": 99.2,
  "base_unchanged": true,
  "ship_connection_note": "Elevated passage uses separate grade; ground hub endpoints snapped to grid, final exact shore link and elevations require validation.",
  "gates": [
    "Build base port independently first",
    "Validate each stunt swept approach and landing; route graph is conceptual",
    "True vert, sphere and loop separate fixture tests; loop cannot be required for circulation",
    "Rooftop structural access and return",
    "Ship deck and gangway clearance, water recovery",
    "10 minute free skate in both directions; measured performance on A15"
  ]
}
```

## Required next steps
Use R5 JSON as authoritative over earlier coordinates. Keep deferred candidates in register rather than force placement. Resolve all crossing pairs, actual grade and junctions, traffic segregation, lighting/drainage, structural and ship access, and verify route/stunt collisions. Test genuine vert and inverted contact in isolated scenes. Do not certify map or claim playable from planning alone. Preserve all R4 architectural and street detail requirements.
