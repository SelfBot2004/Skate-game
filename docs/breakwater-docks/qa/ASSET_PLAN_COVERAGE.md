> R8: [asset reconciliation](../R8/ASSET_RECONCILIATION.md) and [tracker](../R8/CONSTRUCTION_TRACKER.json). Live evidence ledger remains authoritative; unmapped does not mean absent. No additional coverage promoted by planning.

# Breakwater Docks: full planned asset checklist

The [machine-readable coverage ledger](asset-plan-coverage.json) keeps all
**315 asset types** from the original R7 Asset Register. A row is a type,
not the number of instances requested. Some rows are meshes; others are
terrain, signs, building systems or entire skate assemblies. The plan's
placement and approval rules are unchanged.

- **Native preview:** at least one exact type has a checked Godot
  location. This does not mean every occurrence is placed or released.
- **Visual-only preview:** real mesh shown for context, without operational
  machinery, collision or access implied.
- **Candidate not placed:** backed by a model/plan reference but still
  unplaced for this use.
- **Held:** a specific design is blocked pending shape, support, access,
  traffic, skate or licensing clearance.
- **Not yet mapped:** no exact evidence row has been registered. Existing
  work may be present; confirm it rather than marking it done or rebuilding
  it blindly.

The source [evidence map](asset-plan-evidence.json) gives the A-number,
native host, evidence paths and what was actually checked. For a bulk
placement, keep all positions in the tested scene or placement manifest.
A similar name or a screenshot alone does not establish coverage.

No road, crossing, occupied building, freighter deck or hero ramp is
approved just because its nearby visual asset was placed. Use one terrain
owner per preview and keep the original barrier and skate-clearance
checks with each addition.

## Regenerate

```sh
python3 tools/breakwater_qa/asset_plan_coverage.py > docs/breakwater-docks/qa/asset-plan-coverage.json
python3 tools/breakwater_qa/asset_plan_coverage.py --verify
python3 tools/breakwater_qa/test_asset_plan_coverage.py
```
