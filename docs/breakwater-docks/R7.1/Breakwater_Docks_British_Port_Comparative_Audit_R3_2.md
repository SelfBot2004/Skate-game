# Breakwater Docks — comparative British port audit

**Design addendum to R3.1 | 17 December 2026 | Recommendations only, no coordinate changes or Godot implementation.**

## Scope and baseline

Inspected `Breakwater_Docks_Masterplan_R3_1.json` (461 entries, 25 building schedules, 138 stunt anchors, eight hero attractions, 16 industrial waste compounds, 17 roads, 28 skating routes, 10 footpath links, one scenic rail alignment) and `Breakwater_Docks_Architecture_and_Street_Schedule_R3_1.md`. Land polygon is 183,092 m² within a 450 × 450 m envelope. Compare against real port operators, government guidance and Historic England; references are at the end. The proposed fictional port should be a compact general cargo and marine service facility with converted recreational areas, not a miniature copy of every UK terminal. Preserve the seam-free redevelopment and eight hero attractions. The entries below identify missing dedicated systems or features that exist in outline but lack spatial detail; they do not imply that all similar props are absent from the existing game.

## Precedents and lessons

| Reference | Observed real facility | Fictional adaptation |
|---|---|---|
| Grimsby East | Fishing/seafood heritage, offshore wind support, vessel lifting and repair | Retired slipway/repair basin with believable marine service frontage; small service craft |
| Tilbury | Container and RoRo facilities, rail-connected warehousing, chilled and grain storage | Freight loading and inspection sequence; cold-store annex; selective bulk-cargo landmark |
| Avonmouth/Royal Portbury | Bulk terminals, grain stores, silos and conveyors | One compact grain/aggregate handling installation, optionally off-map skyline |
| Southampton | Multi-level vehicle storage facilities | Optional converted two-level vehicle deck, only if sufficient space exists |
| Liverpool | Dock locks, bridges and historic marine infrastructure | Fixed lock/bridge composition and landmark machinery house, only if basin hydraulics justify it |
| Tyne | Heavy-lift/project cargo, cranes, fabrication and open storage | Heavy-load marshalling apron, steel or machinery delivery cluster |
| Hull and Grimsby historic docks | Hydraulic accumulator towers and associated dock equipment | Individual heritage landmark, not another identical warehouse |
| Immingham/Poole | Port health and physical cargo inspection | Small dedicated inspection annex; not just customs office paperwork |

## 24 candidate improvements and acceptance rules

Priority A = resolve or specify before geometry freeze; B = distinctive additions if a verified footprint exists; C = skyline/optional alternatives. All dimensions are preliminary game blockout allowances, not legal or structural standards. No new feature may displace an existing hero, obstruct its approach or fill a quiet circulation area merely to increase count.

| ID / priority | Feature / status in R3.1 | Placement and relationships | Art and skating implications |
|---|---|---|---|
| PA01 A | Retired ship repair slipway / not explicitly mapped | Waterfront near B18/B12; reserve a dry, separated bay, survey basin and ship manoeuvring first | Sloping concrete, rails or cradles as scenery, drainage, repair stairs, side-wall transitions; rolling exit; no launch into water |
| PA02 B | Dry dock / alternative to PA01 | Only if distinct land and water footprint exists; can replace generic yard | Terraced walls, docking blocks, caisson silhouette, pump hut; converted dry bowl, not active dock; no duplicate hero quota |
| PA03 A | Actual rail freight loading frontage / partial | RL01 is scenic western alignment, B25 is in eastern interior; relocate B25 or replan non-operational rail frontage near western edge | Sleeper/rail geometry, ballast, buffer stops, canopy, static freight wagon, grade-separated public links; no wheel traps on riding route |
| PA04 A | Ship waste reception / land waste already mapped | Marine utility apron Y06, segregated quay-side service access; use existing compound if suitable | Labelled collection containers, enclosed waste station, protected service route; no new random bin clusters |
| PA05 A | Water supply/shore service points / partly in dressing catalogue | Beside appropriate berth, match vessel connections and service path | Meter cabinet, hydrant or hose point, cable trench, service markings; keep deck access clear |
| PA06 A | Clean/contaminated drainage zoning / gullies mapped, system unspecified | Workshops, washdown, refuelling/plant areas; separate roof-water routes, inspection chamber and protected separator where appropriate | No arbitrary open gutters across skate lines; render flush covers, downstream outfalls and local dampness; civil engineer review for actual design |
| PA07 A | Berth construction package / partly mapped | Every berth: crest, apron, quay wall, fender line, mooring furniture, ladder and land-water boundary | Distinct concrete joints, tidal marks, steel piles where appropriate, coherent water datum; physical collision and water recovery |
| PA08 A | Cargo workflow / partial | Security → weighbridge → marshalling → shed/yard → quay; document empty and occupied bays, no crossing active skate launch/landing | Parking and cargo clusters have purpose; implement static vignettes first |
| PA09 A | Physical cargo inspection annex / office exists, no inspection bay schedule | Repurpose part of B16 or nearby freight shed; only if port handles relevant cargo | Separate inspection shutter, sampling bench, hold area, driver waiting access; no actual inspection gameplay required |
| PA10 B | Cold store / absent as distinct building | Adapt a shed bay near inspection and refrigerated parking, not new generic warehouse | Insulated panels, refrigeration units, dock seals, frosted glazing, reefer sockets; retired exterior bank isolated from services |
| PA11 B | Compact RoRo linkspan and marshalling lanes / not mapped | Alternative small berth, not H04 gangways; if no space, depict outside playable port | Steel hinged deck, shore abutment, ramp markings, trailer staging; static retired equivalent if skateable |
| PA12 B | Heavy-lift laydown / partial cargo yard | Y01/Y02 or selected freight apron with verified crane working envelope | Steel sections, machinery modules, timber dunnage, parked lifting gear; retired adjacent banks, no skate through lifting zone |
| PA13 B | Marine lift / not specified | Workshop-facing slipway or repair quay; alternative to large dry dock | Travel-lift gantry, boat cradles, slings as visual elements; protect machinery clearance |
| PA14 B | Hydraulic accumulator or dock clock tower / no dedicated landmark | Heritage courtyard near B13/B20; reuse existing building program where practical | Brick pilasters, arched openings, cornice, clock or machinery house; use surrounding plinths for technical lines, not active tower mechanisms |
| PA15 B | Lock gates and swing bridge / basin does not yet justify lock | Only after decide tidal vs impounded basin; static bridge with actual land connection, avoid blocked ship route | Gate recess, masonry abutment, parapets, machinery shed, level transitions; no compulsory bridge gap or moving collision |
| PA16 B | Port tug/service boat/crew launch / original decorative craft exists, R3.1 not spatially scheduled | Spare berth outside freighter and basin entry; reuse existing accepted assets | Distinct hull, fenders, pontoon and gangway; scenery by default |
| PA17 C | Grain silos, elevator headhouse and conveyor / absent | Compact bulk terminal adjacent to warehouse/berth or distant skyline; only if cargo story includes grain | Cylinder/box structures, trussed conveyor, dust extraction, ladders; no unsupported elevated ride surface; don't consume vert court |
| PA18 C | Vehicle storage deck / ordinary parking exists | Optional converted two-level deck with ramps near campus/dispatch if area and access allow; alternative to building cluster | Structural columns, ramp profile, crash barriers, directional markings, roof deck; continuous return path and real ceiling clearance |
| PA19 B | Covered all-weather cargo shed / generic transit shed exists | Upgrade one existing transit building instead of adding another | Deep canopy, high-clearance crane runway, weatherproof openings; dedicated retired indoor skate bay |
| PA20 B | Rail/road historical fabric / not specified by segment | Retired industrial spur away from live-looking freight edge | Recessed rails, inset setts, old loading platforms, patched ballast; flush wheel-safe transitions and credible retirement story |
| PA21 A | Port-specific wayfinding / generic sign requirements | Gates, internal junctions, shed doors, berth entrances, public/retired path decision points | Consistent fictional port logo, shed and berth numbers, direction signs, weight/headroom notices only where relevant; no imitation actual credentials |
| PA22 B | Operational welfare details / facilities scheduled | Existing B03/B04/B21 and marine stores; no new building needed | Shift noticeboard, lockers, PPE silhouettes, boot scrapers, cleaning bay, sheltered bench, delivery doors; coherent occupied lighting |
| PA23 A | Building façade access matrix / not mapped | All 25 buildings; specify personnel, cargo, service and emergency openings and their clear approaches | A building facing the wrong way is not complete even if footprint QA passes; elevation/section QA, no doors opening onto ramp or water |
| PA24 A | Outside-world context / scenic boundary partial | Outer edge only, continue roads/rail visually beyond playable boundary; distant cranes, warehouse silhouettes, seawall and vessel silhouettes | Credible port beyond map, low-detail background, no inaccessible area presented as a playable route |

## Existing R3.1 engineering conflicts that must not be buried by new assets

1. **Rail inconsistency:** RL01 follows the western boundary around x = −350 m. B25 occupies x = −98 to −65 m. Its promised rail-facing canopy is roughly 250 m from the mapped rail alignment in X alone. Either repurpose B25 as a distribution store or reserve a real rail-side loading apron and relocate its rail function. Do not pretend a warehouse is rail-served from the name alone.
2. **Full mega-ramp footprint:** A15 reserves 66 m length, while the prior ramp profile needs 137 m. A real full-profile reservation or an explicitly redesigned and tested ramp is required; H01 is only the separate giant quarter reservation. Do not silently compress the signature drop/runout.
3. **Forty road-crossing pairs:** no change to the unresolved register. Establish vehicle activity state, visibility, grades and clearance before assigning crossings. No required stunt crosses live-looking freight movements.
4. **Ship:** two gangways and shore approaches are in the plan, but actual hull outline, vessel clearance, shore/deck grades, railings and safe exits are outstanding. The 110 × 20 m rectangle is a reservation, not a vessel hull. Don't add a lock or second berth before checking entrance/berth envelopes.
5. **Coverage:** 100% of 892 sampled points within 40 m of a mapped stunt anchor is Euclidean proximity, not travel distance. Add route-network distance and 3D access to actual playable features, entry/exit checks, and test every district at board height. Remove anchors that merely occupy dead space but aren't reachable or fun.
6. **Building geometry:** all 25 schedules remain concept assemblies. E.g. B08's mono-pitch proposal has a low eaves height of only 2.53 m; a loading shutter or vehicle access must be on an appropriately high side or the roof/span must change. Explicitly set roof ridge/slope direction, door height and clear opening before mesh generation. All façade access, fire, service and HGV swept-path checks remain open.

## R3.2 design decision / recommended scope

Add the slipway, coherent rail frontage, berth systems, cargo inspection and heritage tower first; integrate with existing buildings rather than adding everything. A compact general cargo port can plausibly combine containers, breakbulk and marine repair. Cold storage is optional; a major bulk terminal, full vehicle export deck and operational lock are alternatives or background rather than mandatory. Keep the eight hero attractions and make the retired slipway a supporting medium-to-major line unless a hero is explicitly replaced. Reserve an actual approach, landing, accessible circulation and return envelope for each. Don't increase map size unless a tested footprint demonstrates it is necessary. Maintain old seam removal and all UK street, architectural, lighting and asset-variation specifications. No new coordinates until the crossing and access audit is reconciled with these candidates.

## Source register (operator/official references)

- Grimsby East: https://www.grimsbyfishdockgroup.co.uk/port-of-grimsby-east
- Grimsby Shipyard Services: https://www.grimsbyfishdockgroup.co.uk/grimsby-shipyard-services
- Forth Ports Tilbury: https://forthports.co.uk/our-ports/tilbury-london/
- Forth Ports storage: https://forthports.co.uk/warehouse-and-storage/
- London Container Terminal: https://www.londoncontainerterminal.com/terminal-details/
- Bristol dry bulks: https://www.bristolport.co.uk/trades/dry-bulks/
- Portbury conveyor context: https://www.powersystemsuk.co.uk/projects/bristol-port-royal-portbury-dock-ship-loader/
- Southampton multidecks (project engineer): https://calcinotto.co.uk/projects/abp-multidecks/
- Liverpool marine information: https://www.peelports.com/marine/our-ports/liverpool/
- Gladstone Lock: https://www.peelports.com/news-articles/peel-ports-historic-gladstone-lock-gets-10-million-upgrade/
- Port of Tyne project cargo: https://www.portoftyne.co.uk/cargoes/project-cargo
- Historic England Tilbury hydraulic pumping station: https://historicengland.org.uk/listing/the-list/list-entry/1065140
- Historic England Grimsby Royal Dock lock: https://historicengland.org.uk/listing/the-list/list-entry/1379869
- NELC Immingham port health: https://www.nelincs.gov.uk/immingham-border-control-post-keeping-the-borough-safe-one-import-at-a-time/
- Government BCP facility guidance: https://www.gov.uk/guidance/applying-to-set-up-a-border-control-post-at-your-port-or-airport
- MCA marine safety code: https://www.gov.uk/government/publications/port-marine-safety-code
- MCA port waste management: https://www.gov.uk/government/publications/mgn-563-mf-amendment-2-port-waste-reception-facilities-and-management-planning/annex-d-port-waste-management-plan-a-guide-to-good-practice
- Environment Agency drainage/pollution guidance: https://www.gov.uk/guidance/control-and-monitor-emissions-for-your-environmental-permit

All adaptations are fictional game design recommendations, not surveys, actual port security maps, real-world engineering or compliance certification.
