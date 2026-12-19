# Breakwater Docks: third planned asset pass

This opt-in pass uses the prepared architectural, utility and original
smooth skate packs. Long building runs are assembled from repeatable
parts; those are not counts of different source assets.

| Area | Installed walkthrough detail | Access |
|---|---|---|
| B05/B06 western freight sheds | 12 roller shutters, four gutter runs assembled from 154 sections, 76 brackets and eight downpipes. | Loading shutters stay visibly closed; safe markings and existing staff exits unchanged. |
| B11/B12 marine buildings | 10 Pack 06 wall fittings: 3 condensers, 4 floodlight fixtures and 3 security lamps. | Unpowered visual fixtures; no new collision, routes or operating machinery. |
| B17–B20 east service frontage | Eight unpowered wall lights, two per host; mounted above the service paths. | No formal road signs or active traffic control added. |
| B03/B04/B15 welfare/service walls | Four external AC units and three wall lights. | External fittings only; interior routes and doors stay as before. |
| B27 north utility pocket | Five Pack 05 pipe spools in two supported plant units. | South candidate rejected because it would occupy road/staff route reservations. No servicing route opened. |
| H02 | A 5.8 m halfpipe with 12 m ride width, original Pack 20 visual mesh and its dedicated ride collision. | Closed prototype, not proof of the full surveyed H02 hero design. |

Use `res://examples/breakwater_r74/BreakwaterR74PremadePass3QA.tscn` to
open the combined preview. The gameplay entry scene and existing holds
are untouched. Imported model rights and exact conversions remain in
adjacent source notices; the three reusable Pack 06 models are each
stored once and shared across placements.

## Test results

The [combined native check](premade-pass3-native.json) passed 13,079
assertions. All 787 original collision shapes and all 11,525 road and
747 reserve/access probes stayed exact; this pass adds 57 collision
shapes. Local support and reserve checks are linked below.

- [B05/B06 freight façades](freight-facade-footprints.json), [marine fixtures](marine-utility-facades.json)
- [B17–B20 wall luminaires](warehouse-wall-lights-native.json), [welfare walls](occupied-welfare-assets.json),
  [B27 plant](b27-pipe-plant-native.json)
- [H02 native geometry and stock runs](h02-vert-trial-native.json) and
  [footprint](h02-vert-trial-footprint.json): 3,506 checks, 0.10413 mm worst
  measured curve-to-flat step, 12 rollups/returns, six drops to the
  opposite bank and two flat ollies all completed on the stock rig.
  Deck access, coping tricks and the 8 m × 24 m hero specification remain
  separate work.

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_premade_asset_pass.gd -- \
  res://examples/breakwater_r74/BreakwaterR74PremadePass3QA.tscn \
  --against=res://examples/breakwater_r74/BreakwaterR74PremadePass2QA.tscn \
  --mount=Pass3FreightFacade --visual-mount=Pass3Marine \
  --mount=Pass3Welfare --mount=Pass3Plant --mount=Pass3Vert --mount=Pass3Street
```

No Android framerate or play-release claim is made. The
[full R7 asset checklist](ASSET_PLAN_COVERAGE.md) links witnessed plan
types and tracks the rest without treating an unmapped type as absent.
