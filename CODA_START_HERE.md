# Coda start here
Active production world: Breakwater Docks R7.4. Start on breakwater-road-handoff, preserve existing construction. Read BREAKWATER_HANDOFF.md and applicable AGENTS.md instructions. Inspect current HEAD and local work before editing. Development contains additional hero prototypes; reconcile selectively, never overwrite the recovered road baseline. Private APK v0.4.1 is older.
## Task routing
- Current verified state and execution gates: [project status](STATUS.md)
- Plugin priorities: [Breakwater override](tools/BREAKWATER_TOOLCHAIN_OVERRIDE.md)
- Plugin installation: [master list](tools/CODEX_TOOLCHAIN_MASTER.md), [downloads](tools/PLUGIN_DOWNLOADS.md), [review](tools/PRODUCTION_PLUGIN_REVIEW.md)
- Assets: [acquisition](tools/FREE_ASSET_ACQUISITION.md), [inventory](tools/ASSET_LIBRARY_MASTER.md)
- Optimisation: [LOD and streaming](tools/WORLD_LOD_STREAMING_SPEC.md)
- Sandbox: [master plan](tools/SANDBOX_MASTER_PLAN.md), [implementation matrix](tools/SANDBOX_IMPLEMENTATION_MATRIX.md)
- Current construction: [handoff](BREAKWATER_HANDOFF.md), [road ledger](docs/breakwater-docks/qa/road-link-pass-progress.json), [asset coverage](docs/breakwater-docks/qa/asset-plan-coverage.json)
The Breakwater override controls plugin priorities. Existing coordinate registers and ledgers control map construction. Generic plans are supporting proposals, not release approval.
## Start commands
```sh
python3 tools/breakwater_qa/production_preflight.py
python3 tools/breakwater_qa/test_production_preflight.py
```
Inspect actual engine and Blender versions, existing dependencies and QA commands. Install compatible free commercial-use tools from official sources only, record versions/licenses/hashes, smoke test individually. Do not install alternative terrain/road/physics systems automatically. Use existing asset coverage ledger before sourcing. Keep closed fixtures and acceptance thresholds intact. Reproduce existing tests, prioritize contact defects, integrate in isolated stages. Target Galaxy A15 5G, Compatibility renderer, 30 FPS baseline/60 stretch, offline, zero mandatory cost. Preserve QA/handoff budget. Report actual downloads, installations, tests, failures and source commits separately. No claim that plugins are installed or scripts executed by this handoff.
