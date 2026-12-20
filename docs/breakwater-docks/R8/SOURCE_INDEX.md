# Canonical R8 source index
R8 coordinates execution; R7.4 controls design. Apply explicit overlay fields in order; no automatic deep merge of incompatible arrays. Preserve unaffected IDs and holds.
1. ../R7.1/Breakwater_Docks_Masterplan_R7_1.json — baseline 897 entries, building/access and geometry.
2. ../R7.1/R7_2_Traffic_and_Detail_Register.json — traffic, crossing, marking, junction/gate decisions.
3. ../R7.1/R7_3_Whole_Map_Corrections.json — point/path, hero access, apron, ship, HGV corrections.
4. ../R7.1/R7_4_Integration_and_Stunt_Register.json and R7_4_Whole_Map_Regression.md — changed levels, waste/B28, hero and 87 stunt assemblies, acceptance.
5. ../R7.1/Breakwater_Docks_R7_1_Terrain_and_Levels.json, Breakwater_Docks_R7_1_Building_Parking_Register.json — subject to later explicit overrides. Breakwater_Docks_R7_Asset_Register.json — 315 types.
6. ../qa/ROAD_PATH_WORKFLOW.md, road-path-workflow-status.json, road-link-pass-progress.json — live closed geometry evidence; separate fixtures.
7. ../qa/asset-plan-evidence.json, asset-plan-coverage.json — exact A-ID placement evidence; not released.
8. CONSTRUCTION_TRACKER.json — derived snapshot, source ledgers always prevail.
9. Root BREAKWATER_HANDOFF.md — fixture commands and historical evidence.

Root tools/: BREAKWATER_TOOLCHAIN_OVERRIDE.md, CODEX_TOOLCHAIN_MASTER.md, SETUP_QUICKSTART.md, TOOLCHAIN_SETUP_RESULTS.md, toolchain-setup-lock.json, REMAINING_PLUGIN_BATCH_LOCK.json, blender/EXTENSION_CACHE_LOCK.json, PLUGIN_DOWNLOADS.md, plugin_setup_sources.json, RESOURCE_FALLBACK_CATALOGUE.md, ASSET_LIBRARY_MASTER.md, FREE_ASSET_ACQUISITION.md, WORLD_DRESSING_LIBRARY.md, WORLD_LOD_STREAMING_SPEC.md, SANDBOX_IMPLEMENTATION_MATRIX.md. Read actual setup status before downloading. Art manifests and credits under art/bd04/ and art/docks_props/. tools/asset_intake.py is for new staged assets, not retroactive approval.

Update live evidence first then reconcile tracker, compare IDs and counts. Unreconciled does not mean absent. No coordinate changes or consolidated runtime claimed.
