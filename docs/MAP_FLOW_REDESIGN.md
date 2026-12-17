# Skate-first map redesign — initial layout pass

Status: design and reserved footprints only; no runtime geometry changed or tested. Preserve the existing main scene and QA baselines. This supplements the previous design with a varied transition roster, not a mandate to put every obstacle on every map. User priority: fun, sensible interconnected skating; true vertical lips on selected ramps; halfpipes, quarters, a loop and a spherical deep bowl end.

## Shared design rules
- Start from skating lines and recovery, then put buildings, props and lighting around them. Never put props in landing, takeoff or camera corridors. One obvious primary circuit, an easier bypass, multiple optional trick branches, deck access and a way out of every pocket. No compulsory gap, loop or blind vertical drop. Spawn on flat or clearly labelled deck, oriented along the route.
- Keep street, flow and extreme areas distinct. Mix banks, hips, rollers, spines, stairs, rails, manual pads, transfer ramps and bowls; avoid repeated parallel identical lanes. Aim for two or more connected obstacles in each standard line, with a clear reset path. Test at actual approach speeds.
- True vert quarter: arc parameterized by z=R sin(theta), y=R(1-cos(theta)), theta=0..pi/2; optionally extend upward at fixed z for vert. Mirror for halfpipes. Use tangent-continuous transitions, proper coping, access decks and supports. The lip is vertical, not a right-angle kink in the riding surface. A raised halfpipe needs lateral access/egress; sunk bowls require cutting the ground render AND collider.
- Spherical pocket: open-ended deep bowl with a rounded, approximately spherical end, connected to the main bowl with a tangent-continuous throat. Start with a vertical rim, not an enclosed or fully inverted sphere; tune a separate oververt variant later. Maintain an easy exit and do not accidentally seal a rider inside.
- Loop: dedicated Summit stunt feature, not part of mandatory circulation. Build small isolated variable-radius loop fixture first. Lower curvature radius near top than base; tune with measured speed, normal reaction and swept contact. No invisible magnets, forced path, speed injection or teleport. Low-speed fall is valid; provide recoverable bailout and separate straight bypass. Never mark as playable until validated.
- Existing CharacterBody3D has 78-degree floor limit, so vertical/inverted physics are a distinct engineering task. Use contact normals, local tangent gravity, velocity transport and swept wheel/board contacts, with unilateral support: release when required inward normal reaction is nonpositive or at lip. Test airborne re-entry, bails and camera. Don't globally set floor_max_angle to 180 degrees.

## Map identities and intended lines
| Map | Signature obstacles | Intended route |
|---|---|---|
| Breakwater Docks BD-04 Rev D | Preserve 15m mega-ramp and working port; add 4–5m steel halfpipe, 6–8m quarter, industrial banks/hips and coping in a verified spare hardstand | Freight Quay -> Freight Skills -> transition court -> return to quay. Separate warehouse roof and crane lines. Do not cut waterfront, access, roads or existing landings. |
| Metro Plaza | Street rails/stairs/manuals, 3m halfpipe, 2.5/3.5m quarters, 4.5m deep bowl | Street -> transfers -> bowl apron -> halfpipe -> street; central flat promenade and optional technical lines. |
| Summit Stunt Park | 8m halfpipe, 12m mega quarter, 10m drop and catch, 6m spherical bowl end, 8m experimental loop | Warm-up -> vert -> spherical pocket return; separate air/loop circuit with bypass and recovery. |
| Weir Park | Preserve existing dish and bypass; add connected hips, small vert extension and a rounded deep-end pocket if terrain and hydraulics allow | Dish -> hip -> deep pocket -> side exit -> bypass. Preserve tested rail and feeder; no loop. |
| Pumpworks | Preserve spillway and crossover; add spillway-adjacent quarter/return bank and transfer hip in spare apron | Spillway -> catch deck -> quarter -> side return -> start; no obstruction of original catch deck. |
| Practice Plaza | Small mini ramp, forgiving opposing quarters and banks, low rails | Easy repeating figure-eight; no mandatory vert or gaps. Preserve original test lanes as separate variant. |
| Street District | Quarter against appropriate retaining wall, bank-to-bank, stairs, rails, manual pads | Connected city-block loop, plazas and alleys; no giant halfpipe or loop. |
| Ramp Laboratory | Original 3/15/35/80/150m test ramps | Preserve existing physics regression fixtures; isolated new vert/loop test scenes. |

## Initial coordinate layouts
See data/map_flow_redesign.json: Metro and Summit zone reservations, within existing 180x200m and 220x240m envelopes. These replace the grid-of-obstacles design in a future opt-in revision; do not overlay new geometry on old obstacles. Coordinates are preliminary design reservations, not certified rideable footprints. Reserve clear public circulation between zones, then fit actual feature dimensions/footprints, access, boundaries, landing and approach lengths. The dockyard is already detailed: survey its existing geometry and terrain before allocating a new footprint; do not invent a spare area or replace the map.

## Implementation order and gates
1. Add standalone shared transition mesh generator and geometry fixtures, verify 0°/90° tangents, normals, coping, surface seams, correct UVs and actual collision. Keep legacy ramps untouched.
2. Add isolated vert contact fixture and test climb, natural release, re-entry, failed landings, safe reset and camera. Then implement Metro opt-in revision with mini/vert/transfer routes, cut bowl ground collider, and test pedestrian-like return access and all spawns.
3. Build Summit opt-in version: medium vert and open spherical pocket first, loop isolated until physics validated. Keep a straight alternative and unblocked landing paths.
4. Survey and add dockyard transitions only where verified unobstructed; retain BD-04 silhouette, dimensions, architecture, graffiti/material direction and port logic. Review board-height and overhead captures. Then adapt Weir, Pumpworks, Practice and Street.
5. Test at 30/60 render FPS with fixed physics, route chaining, 10-minute free skating, failed attempts, touch controls, collision sweeps, map switching, device frame times and memory. Use actual footage and logs, never claim that planning or importing proves playability. Preserve high-resolution art masters and use scalable runtime settings, including requested 1440p option.
