# Ramp design and acceptance specification
User requirement: several big and genuinely massive ramps, not merely small obstacles scaled up visually. This is a proposed build specification, not a runtime result. Keep the existing five-lane QA geometry unchanged as a baseline; add production geometry as a separate version or map. Preserve all five drop heights.

## Ramp Lab production roster (metres)
| Lane | Vertical drop | Descent length | Deck width | Kicker rise | Kicker length | Tier |
|---|---:|---:|---:|---:|---:|---|
| starter | 3 | 12 | 8 | 0.75 | 7 | Beginner |
| big | 15 | 40 | 12 | 3.75 | 12 | Big |
| giant | 35 | 85 | 16 | 5 | 24 | Giant |
| colossus | 80 | 180 | 22 | 10 | 40 | Massive |
| skyline | 150 | 330 | 30 | 16 | 65 | Extreme fictional |
Dimensions are starting targets, not proof of rideability. In particular the 80 and 150 m drops are intentionally fantastical game structures; use telemetry to tune kickers and landing profiles. Existing QA expects fixed descent lengths and runout endpoints; do not silently change those tests to match a new geometry.

## Mega Arena — three distinct spectacular lines
- Big Air: 25 m drop, broad launch, optional 12–18 m gap variant, wide sloped landing, flat return route.
- Titan: 60 m drop, long smooth descent, large transition, optional 25–40 m gap variant, landing slope matched to measured launch trajectory.
- Skyfall: 120 m drop, dramatic high start platform and support tower, broad descent and optional 45–70 m gap variant. Fictional stunt mode, not a realistic skate venue.
Gap widths are tentative tuning ranges, not guaranteed clearance. Each line must offer a continuous no-gap practice bypass, separate start and landing spawns, and one-tap retry. Use engine-recorded launch positions and velocity distributions to locate and shape landings; tune at multiple entry speeds rather than assuming ideal ballistic range. If gaps fail, ship continuous variants first. Prioritize 35/80/150 m Ramp Lab plus Big Air/Titan before Skyfall. No compulsory tricks or unlocks.

## Other parks
Warehouse: 1.2–2 m beginner banks, 3 m mini ramp, 5 m quarterpipe, 8 m halfpipe. Street Plaza: 0.5–2 m banks, 3–5 m quarterpipe at a boundary, stair/ledge routes. Concrete Flow: 1.5–3 m bowls with a 5–6 m deep advanced section, hips and continuous pumping lines. All sizes are proposed and must fit actual character scale.

## Geometry requirements
- Use real curved mesh profiles, smooth rideable transitions at flat-to-slope and slope-to-flat joints, consistent winding, sufficient collision tessellation where curvature is high. Prefer tangent continuity everywhere and curvature continuity where practical; never use a sudden vertical step or visible faceted jump lip. Validate actual collision normals, not just smooth visual normals.
- Treat each descent, compression, takeoff, flight, landing and braking runout as a connected sequence. Separate kickers from descending slopes; provide generous flat or gently rising recovery area beyond landing. Do not reuse the same five-metre kicker indiscriminately on giant ramps.
- Select transition radii using simulated speed, normal acceleration/contact and controller limits. Where intended launch occurs, release contact naturally without snap pulling rider back down. Do not force floor contact through an inverted loop.
- Include wide safe approach decks, side barriers that do not intrude into skate lines, strong support silhouettes, access stairs/observation platforms as scenery, correctly scaled height markers, bright coping, clear takeoff/landing markings and visible enclosed surroundings. Massive ramps should look massive from both chase and wide cameras; preserve sightlines.
- Landing paths must not throw players into walls or overlapping adjacent lanes. Design reset and runout boundaries for each line's actual bounds, including high-altitude falls; keep collision geometry separate from ornamental details.
- Share meshes/materials, use instanced supports, atlas markings, baked shadows and low-poly distant venue details. Only load active venue. Avoid animated crowds, volumetric lights or real-time reflections on Galaxy A15 5G. Mockups are aspirational; no requirement to reproduce expensive rendering.

## Acceptance gates (real Godot execution)
1. Keep original five-lane reference and engine QA intact. New production lanes require separate fixtures/manifest and report per lane.
2. Record geometry dimensions, launch position/velocity, peak speed, airtime, landing point, impact normal speed, grounded contact, finite state, resets and collision escapes. Measure both manual and assisted routes at several attainable approach speeds; test controlled 50/100/150/200 km/h collision fixtures separately.
3. Test crest release, transition seams, high-speed contact, wheel/capsule swept collision, side boundary contact, camera obstruction, spawn/retry, safe recovery and no stuck inputs. Compare 30/60 FPS render caps with same fixed 60 Hz physics. Tune by actual engine results.
4. Record clean landings for repeatable nominal runs, recoverable misses for off-nominal runs, and no collider tunnelling or invalid positions. Do not artificially accelerate skater, teleport across gaps or report a pass merely because a script returns exit 0.
5. Measure frame time and memory per venue; target 30 FPS sustained and 60 FPS stretch on physical Galaxy A15 5G. Keep 30% session budget for QA/commits/private uploads per EXTREME_HANDOFF.md.
