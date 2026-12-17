# R4 — Port-first construction brief

Base port independent of the skate overlay. Retain the approved skating candidates for a later pass, not as a constraint that forces implausible roads or buildings. The revised land envelope is 599 × 450 m; extension is west only, no internal boundary.

## Changes
- Rail freight shed B25 moved beside its siding, with separate loading platform and HGV apron.
- Historic hydraulic pump house, retired graving dock, repair terrace, service connections and maritime waste reception.
- Staff parking driveway routed to the aisle via the east end rather than through parking bays. HGV staging relocated into larger western yard.
- Original full 137 m ramp reserved separately; no new stunt design.
- Freighter two shore approaches: 51 m each, including indicative 42 m sloping run at 1:12 plus 9 m of landings. Verify access, guardrails, gradients, tides/freeboard and quay geometry.
- Building entrances reserved where 2D clearance permits. Entries that connect to a road edge are not proof of a complete footway. Resolve all missing access and link to protected paths before build.

## Mandatory construction order
- Construct coherent port landform, terrain, quay, dry dock and road graph before any skating geometry.
- Model building shells, architecture and actual operational/service access; verify loading doors, parking manoeuvres, staff circulation and waste collection.
- Fit railway, maritime utilities, drainage, kerbs, UK markings and lighting from verified alignments.
- Validate pedestrian crossings, all building entrances, ship approach grades and site boundaries.
- Only after the base environment passes, review retained stunt reservations and skating overlay separately.

## QA (planning only)
```json
{
  "land_area_m2": 250889,
  "building_road_overlap_warnings": [],
  "route_blocked_footprint_overlaps": [],
  "retained_skate_overlay_footprint_overlaps": [
    [
      "K3-16",
      "H07",
      6.9
    ],
    [
      "K3-22",
      "H07",
      69.3
    ],
    [
      "K3-23",
      "H07",
      199.46
    ]
  ],
  "road_crossing_pairs_to_resolve": 42,
  "base_pedestrian_crossing_pairs_to_resolve": 12,
  "road_surface_connected_components": [
    [
      "E01",
      "E02",
      "E03",
      "E04",
      "E05",
      "E06",
      "N01",
      "N02",
      "N03",
      "N04",
      "N05",
      "N06",
      "N07",
      "N08",
      "N10",
      "N11",
      "N12",
      "R401",
      "R402",
      "R403",
      "R404",
      "R405"
    ]
  ],
  "parking_bay_road_overlap_warnings": [],
  "building_access_reserved": 27,
  "building_access_unresolved": [],
  "mega_ramp_reservation_m": [
    27,
    137
  ],
  "rail_loading_platform_gap_to_shed_m": 0,
  "coverage_proximity": "Not recalculated: focus on base port; old stunt overlay retained as unvalidated candidate data.",
  "limitations": [
    "2D footprint checks only. Road crossings, swept paths, drainage levels, rail turnout design, fire/access requirements, structure and actual Godot geometry remain outstanding.",
    "Existing skate overlay is retained but not the basis of the port design; future revalidation required after base geometry is final."
  ]
}
```

## Reference register
User-provided sources are leads, not verified current clauses. Local precedents and trunk road standards are not universal port rules; verify editions, applicability and paywalled clauses.
- National policy statement for ports: https://www.gov.uk/government/publications/the-national-policy-statement-for-ports
- Port Skills & Safety guidance hub: https://www.portskillsandsafety.co.uk/knowledge-hub/
- Port workplace transport planning (SiP001): https://www.portskillsandsafety.co.uk/knowledge-hub/sip001-guidance-on-workplace-transport-port-and-terminal-planning/
- Port lighting (SiP009): https://www.portskillsandsafety.co.uk/knowledge-hub/sip009-guidance-on-lighting/
- DMRB — trunk road context, not universal port design: https://www.standardsforhighways.co.uk/dmrb/
- Poole streetscape guidance — local precedent: https://live-bcp-bournemouth.cloud.contensis.com/Planning-and-building-control/Planning-policy/Current-Local-Plans/Poole/Docs/Street-Scapes.pdf
- ILP obtrusive light guidance: https://theilp.org.uk/publication/gn01-guidance-notes-for-the-reduction-of-obtrusive-light/
- Skateboard GB facilities guide — later overlay: https://skateboardgb.org/skateboard-facilities-guide
- Trelleborg bollard examples: https://www.trelleborg.com/en/marine-and-infrastructure/products/bollards

Reuse R3.1 architecture/street schedule for existing buildings except changed B25; R4 coordinate JSON and embedded building schedules supersede conflicting dimensions. No claim of Godot implementation or regulatory compliance.
