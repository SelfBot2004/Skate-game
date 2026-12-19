# Breakwater Docks: second planned asset pass

Six parallel placement lanes used the surveyed plan to build working
zones without scattering props over roads or approaches.

| Area | Premade placements | What changed |
|---|---:|---|
| Western freight, Y01 and Y02 | 37 | Six 20-foot containers, two forklifts, 28 pallets in 12 small stacks, one storage rack. Central turning/loading lanes left open inside the closed preview; Y42 remains empty. |
| H04 cargo berth and east wharf | 10 | Moored 107 m freighter, wall fittings, four crane rail sections forming 40 m, and three shore-side service props. No boarding route or operational crane. |
| E03 central and E06 workshop verges | 12 | Four lamps, four bins, two channels and two inspection covers outside the native roads. Both separate previews passed. |
| B10 weighbridge exterior | 8 | One service cart, three cartons and four totes in three side/rear pockets, without occupying the weigh deck or doorway. |
| B24 workshop stock | 6 | Welding cart, shared storage cart, three crates and a pallet. Cart/crate models are shared with B10/B24 rather than copied. |
| Skate destinations | 2 | T07 courtyard quarter and RT25 plaza funbox. RT25 crossed in all 12 stock trials, but two high-speed trials flew over the deck rather than remaining grounded. |

**75 new premade placements** in this batch, distinct from the first
36. All lanes are opt-in. Agreed manoeuvre strips, guarded sites and
crossings remain protected. One model can have multiple visible meshes
and shapes, so mesh and collider counts are not placement totals.

The merged district scene is
`res://examples/breakwater_r74/BreakwaterR74PremadePass2QA.tscn`.
The road furniture scenes have their own E03/E06 terrains and are not
mixed into that scene. All imported asset source notices remain adjacent
to the model files. Existing authoring and release routines are unchanged.

## Verification

The [integrated district check](premade-pass2-native.json) passed 13,036
assertions, retained all 747 earlier collision shapes, and showed no
floor change on 11,525 road plus 747 reserved-access probes. The independent
[E03](e03-service-verge-native.json) and [E06](e06-service-verge-native.json)
tests passed 1,965 native checks combined and retained both barriers and
all original shapes in each separate scene.

For targeted results see [freight](western-freight-asset-clearance.json),
[waterfront](basin-cargo-east-wharf.json), [B10](weighside-assets.json),
[B24](b24-service-stock-native.json) and
[the skate trial](T07-RT25-practice-native.json). Eleven new compatible
GLBs total 4,689,944 bytes before Godot import, with only one shared copy
of each B10/B24 stock model. No phone frame-rate claim.

Run the integrated regression after Godot asset import:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_premade_asset_pass.gd -- \
  res://examples/breakwater_r74/BreakwaterR74PremadePass2QA.tscn \
  --against=res://examples/breakwater_r74/BreakwaterR74PremadeAssetPassQA.tscn \
  --mount=Pass2WesternFreight --mount=Pass2BasinWharf --mount=Pass2Weighside \
  --mount=Pass2Workshop --mount=Pass2SkatePractice
```

The [full asset checklist](ASSET_PLAN_COVERAGE.md) preserves all 315 original
R7 asset types and distinguishes tested preview evidence, visual-only
assets, holds and types still needing evidence. This batch is not a
claim of complete plan coverage or Android performance. The default
playable scene and existing road/stunt barriers remain unchanged.
