# British street, pathway and site-planning standard (game design)

Status: proposed design acceptance criteria, not construction drawings or a compliance certificate. Applies to future map revisions; preserve verified existing geometry and active skate routes. Set in fictional England; reference national and North Lincolnshire guidance. Dimensions below are game design starting points, not statutory universal minima.

## Planning sequence
1. Survey terrain contours, existing waterfront/rail/warehouse geometry, access points, entrances, loading doors, gates, viewing and skating destinations. Place a small hierarchy of streets and direct walking desire lines before subdividing blocks. Keep straight industrial alignments where operationally justified. Do not generate a rectangular road grid or random curves.
2. Build a route graph with nodes for entrances, junctions, crossings, deck access, parking, loading and emergency access; edges carry mode, hierarchy, width, grade, geometry, allowed users and surface. At least one accessible continuous route connects public entrances to every public skate court and spectator zone; provide direct pedestrian shortcuts and avoid unnecessary crossings. Restricted quay/rail areas may have staff-only routes; no public footpath ending at water or fenced tracks.
3. Fit carriageway alignment and junction radii to the function and design vehicle. Use spline centerlines with continuous tangent, sampled offset edges and junction polygons; avoid self-intersection, acute unusable islands, redundant roads and arbitrary roundabouts. Model UK left-hand traffic, give-way lines/signage and parking only where plausible. Static vehicles only unless separately approved.
4. Fit building plots, access thresholds, loading aprons, fire-service access, bin storage and service yards to routes. Provide HGV forward egress where practical and test swept paths against walls, kerbs, parked trailers and skate obstacles. Keep freight and public skating traffic separate; no high-speed stunt landing on service road.
5. Build footways with continuous levels, kerb returns, paired dropped kerbs or raised crossings, appropriate tactile surfaces, realistic drainage, inspection covers, furniture zone, lighting and landscaping. Provide drainage fall without needless gameplay lips; avoid poles in clear footway. No random tactile paving or markings.
6. Integrate designated skate connectors, flat return paths, rolling entrances and optional skateable banks/ledges away from vehicle swept paths. Keep ordinary raised kerbs physically believable, with accessible transitions instead of making every kerb flush. Preserve clear approach, landing and camera envelopes.

## Starting cross-sections (metres)
- Public industrial access: 7.0–7.3 carriageway, 2.0 clear footway where public access exists, separate verge/furniture strip as needed. Widen or adjust for swept paths; not a universal local adoption standard.
- Local urban street: 4.8–5.5 carriageway as a low-speed game starting point; 2.0 clear footway each side where needed; choose actual design vehicle and context.
- Service lane: 3.5–4.0 single-lane indicative only; passing/turning areas and separate protected walking route where needed; not a substitute for emergency vehicle access checks.
- Public promenade/park links: 3–5 clear width, widened at junctions and destinations; ordinary footways normally at least 2.0 clear, not measured including poles or furniture. Aim for gentle gradients and crossfalls; check Inclusive Mobility for exceptions and ramps. Do not label a 1.48m staff inspection margin as a compliant public footway.
- Fire access: reserve unobstructed appliance routes and turning, load-bearing access and suitable access to building elevations; check current Approved Document B for building-specific dimensions and distance requirements. No compliance claim from generic widths.

## Map applications
- Breakwater Docks: retain BD-04 Rev D geometry, working port, gate and 15m ramp. Audit existing roads R01 onward and six footway-phasing corridors; distinguish staff inspection margins from public routes. Use freight spine, quay-aligned roads, warehouse service yards, turning areas, security gate and protected staff access. Add a continuous public skate/footway circuit on the accessible side of barriers; bridge gaps in the walking network using actual surveyed geometry. No arbitrary removal of freight roads or dockyard scale.
- Metro: redesign the rectangular obstacle reservations as irregular plaza blocks around a gently aligned local street, pedestrian-only central promenade and short side connections. Footpaths go directly to bowl, halfpipe, transit-style entrance and seating. No street cutting through a bowl or its runout.
- Summit: perimeter service access, emergency and maintenance spurs, contour-following paths and a broad skater return loop; avoid roads through vert, big-air or loop recovery.
- Weir/Pumpworks: riverside paths, flood infrastructure inspection routes, bridge/sluice service access and believable boundaries; keep water-edge protection.
- Practice Plaza: simple arrival court and loop path, not an urban road network. Street District: irregular British street blocks, alleys with real destinations, kerb ramps, pedestrianised plaza and service yards. Ramp Lab: retain test layout.

## Geometry and gameplay gates
Validate graph connectivity per mode and access permission; junction joins and crossing endpoints; no offset self-intersections; clear footway widths sampled along curves and crossings; accessible route gradients and thresholds; swept-path envelope for car/van/HGV/fire appliance as appropriate; no overlaps with existing obstacles, water, buildings or emergency routes; drainage direction; left-driving signage coherence; safe skate spawns and connected return lines. Inspect actual board-height and aerial in-engine renders. Test skater circulation with physics and camera, not only route graph; confirm no seam, kerb or sudden elevation artifacts. Record exceptions and justification. Keep high-resolution textures and collision separate.

## Guidance consulted (17 Dec 2026)
- DfT Manual for Streets: https://www.gov.uk/government/publications/manual-for-streets
- Manual for Streets 2: https://www.gov.uk/government/publications/manual-for-streets-2
- National Model Design Code: https://www.gov.uk/government/publications/national-model-design-code/national-model-design-code-part-2-guidance-notes-html-accessible-version
- Active Travel England footways: https://activetravelengland.gov.uk/planning-active-places/pavements-and-footpaths
- Active Travel England side-road crossings: https://activetravelengland.gov.uk/planning-active-places/side-road-crossings
- DfT tactile paving: https://www.gov.uk/government/publications/inclusive-mobility-using-tactile-paving-surfaces
- North Lincolnshire local highway guides: https://www.northlincs.gov.uk/roads-paths-and-transport/design-guides-for-new-road-developments/
- HSE workplace roads: https://www.hse.gov.uk/workPLACETRANSPORT/factsheets/roadsystems.htm
- Approved Document B: https://www.gov.uk/government/publications/fire-safety-approved-document-b
- DfT Inclusive Mobility footway width reference: https://www.gov.uk/government/publications/pavement-licences-guidance/pavement-licences-guidance

These are references for believable game environments; legal/adoption requirements depend on site, road authority, building use and the applicable jurisdiction.
