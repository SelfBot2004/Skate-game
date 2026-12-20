> **Construction sessions** follow [AGENTS.md](../../../AGENTS.md) for work order, batching and reporting. Use this reference for the affected features. Retain all design, hold, licensing and acceptance requirements.

# Mandatory road, footway and civil infrastructure acceleration
2026-12-20 — R8 execution only; R7.4 survey, reservations and holds unchanged.

## Use the right tool for the job
- QGIS/PyQGIS and GDAL/OGR: use existing qgis_survey_join_screen.py, road_risk_screen.py, live_road_opportunities.py, road_path_workflow.py and junction_crossing_dependencies.py to choose and screen real work. QGIS 3.40.6 previously projected 25 junctions and 52 crossings across 166 declared legs in 7.7 seconds. Reuse this read-only screen; offsets are not permission to snap the survey.
- Godot Road Generator 0.9.5: actively use isolated layout guides and reusable authoring prototypes, not its default collision. Existing E06 comparison against 441 native collision hits found 0.54 mm worst centreline error, 52.45 mm off-centre and up to 84.75 mm shoulder/footway error. See ROAD_GENERATOR_E06_FIT.md. Default generator is rejected for production ride surfaces. A custom crown/profile adapter may be piloted only against exact native signatures and stock tests; avoid repeating the rejected default fit.
- Existing coordinate builders + Blender bpy/Geometry Nodes: automate road sections from surveyed stations, curvature, crown, width, slope and crossfall; bake controlled asphalt/footway/kerb/verge profiles to local mesh, retain exact native cut edges and one collision owner. Use Curve Fillet, ND, LoopTools, Snap Line, Strip Array, Tech Cables where compatible for visual/structural modules on disposable authoring copies. No smoothing/remeshing of existing skate collision without native and stock proof.
- NumPy/SciPy, GDAL/OGR, existing grade solvers: solve constrained shared-grade junction and driveway interfaces; use Shapely/NetworkX only if available and demonstrably useful for geometry/routing checks. Preserve coordinates, existing grades, crossings, thresholds, drain reservations and exact protected native triangles; do not add a second overlapping collider.
- Godot Debug Draw 3D (isolated diagnostic use): overlay wheel contacts, normals, grade discontinuities, ownership, route envelopes and barriers. Reuse existing focused tests and unchanged stock controller. No threshold relaxation. Native ray coverage does not equal ride approval.
- Terrain3D/HTerrain/BlenderGIS: optional isolated visual or terrain-authoring experiments only; do not replace surveyed terrain, quay/dock levels or existing collision. Use native breakline mesh as authority. No automatic OSM replacement.
- Asset/material tools: Node Wrangler/Ucupaint/Mat Baker for asphalt, patch, concrete and kerb materials; reusable lane/edge paint, stop/give-way lines, arrows and crossing strips driven by R7.2/3/4 registers. Generate paint as visual-only thin overlays or baked texture; no collision lips or floating decals. Use seeded MultiMesh/Strip Array for lamps, bollards, signs, drains, tactile slabs and barriers outside protected envelopes; retain visibility, wheelchair transfer, door/vehicle/skate clearances. Do not treat visual traffic lights as working traffic control. Use glTF Validator and compatible visual-only optimisation.

## Production sequence, not more generic tooling research
1. Run preflight and current queue, select a real remaining interval or shared junction/footway interface. At prior E06 screen no independent qualifying >=8m gaps at 0.4m clearance, so prioritize engineered joins over filler strips; recheck live status. Do not claim all remaining length can be mass generated.
2. Export exact native portal vertices/triangles, terrain owners, datum, closures, route widths and reserved envelopes from host. Use GIS and native grade solver to design constrained interface; keep original host unchanged.
3. Generate a parameterized local road/kerb/footway candidate and matching visual marking/furniture kit. For junctions use one graded shared owner, not intersecting Road Generator ribbons. Preserve turning envelopes, sightlines, drainage, crossfall, pedestrian-priority connections, dropped kerbs and level door platforms. Use proper crossings and local parking access from registers; check HGV sweeps and accessible parking in actual geometry. All proposed, not statutory compliance.
4. Mount only in opt-in fixture. Run spatial clearance/footprint, exact old-face signatures, barrier retention, wheel/capsule native probes, unchanged stock bidirectional traversal/stopping and camera/walking tests. If failure, use debug visualization and focused A/B; after three unsuccessful attempts change method or preserve hold. No opening due to mesh generation alone.
5. Batch repeatable module generation and checks only across compatible sites. Commit scripts, parameters, source IDs, output, evidence and unique chainage once. Reconcile road/path and R8 tracker after evidence. Keep visual assets separate from collision and do not stack fixtures.

## Immediate targets
Use live ledger to prioritize N05/B03/B04 entrance interfaces, N07/B05, N04/VA-Y04/Y05, J08, J16/P71-D, J19 and W402, with their existing holds and failure evidence. Select bounded candidates with actual dependency clearance; do not redo solved fixtures. Pair one diagnostic contact job with one practical automated road/footway/markings or furniture batch each session where feasible. Record exact plugin versions, actual command, output, measured time and QA; use native fallback immediately if plugin is unavailable or incompatible. Preserve 30% session QA reserve.

## Existing runnable entry points
From repo root on actual host, use documented commands and verify CLI help for optional arguments:
```sh
python3 tools/breakwater_qa/production_preflight.py
/usr/bin/python3 -B tools/breakwater_qa/qgis_survey_join_screen.py > /tmp/breakwater-survey-sites.json
/usr/bin/python3 -B -m unittest discover -s tools/breakwater_qa -p test_qgis_survey_join_screen.py
/usr/bin/python3 tools/breakwater_qa/live_road_opportunities.py --minimum-length 8
```
See [road/path workflow](ROAD_PATH_WORKFLOW.md), [QGIS evidence](QGIS_SURVEY_JOIN_SCREEN.md), [Road Generator evidence](ROAD_GENERATOR_E06_FIT.md), [R8 plan](../R8/IMPLEMENTATION_PLAN.md), and [plugin policy](../../../tools/PLUGIN_EXECUTION_POLICY.md). No runtime or installation performed by this documentation change.
