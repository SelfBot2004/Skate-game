# Breakwater Docks: first premade asset pass

This pass adds actual native Godot placements in **six areas**. It reuses
existing credited art where it fits and brings in seven more compatible
model files from the collected Library packs. It does not install the
entire source archive. Textures embedded in GLBs regenerate on import;
generated sidecars and entire packs are not committed.

| Area | Premade placements | Placement and source |
|---|---:|---|
| Freight dispatch, LU02 | 4 | Parked forklift, two pallet stacks and a spare Tevy CC0 lashing rack; loading approach stays clear |
| South Basin quay | 13 | Working-berth crane and tug, parked lift, stores and quay hardware; includes the Tevy CC0 bollard-wall and ladder-recess modules |
| E02 east verge | 7 | Three lamps, two reused inspection covers and two Tevy CC0 recessed channels; not a second N08 drain or an active crossing |
| Gate and staff frontage | 4 | Reused security booth and inactive process mast, two Poly Haven CC0 concrete barriers; also adds original staff signs/rail |
| B23 workshop pocket | 4 | Poly Haven CC0 tool chest plus previously credited workshop props, grouped near the shed without blocking the service route |
| Skate destinations | 4 | Tevy CC0 practice rail at H07, plus bench, planter and bin outside H03's bowl fence |

Model notices accompany the imported GLBs. The new model files total
1,963,248 bytes before Godot import. Existing license/credit notices remain
in place, including those covering the reused forklift and booth. Textures
of the imported chest/barrier were adapted for these previews; see their
model-side source notices. These are placements and collision previews,
not visual sign-off, phone performance approval, or replacement for the
major ramp/road work.

## Native scene entries

- `res://examples/breakwater_r74/BreakwaterR74PremadeAssetPassQA.tscn`
  assembles the district areas on one native terrain.
- `res://examples/breakwater_r74/BreakwaterR74E02FurnitureQA.tscn`
  dresses the separate E02 realignment trial. Loading it into the
  district assembly would create a duplicate terrain owner, so it stays
  as a standalone preview.

Both scene entries are opt-in. The playable game, road layout, crossing
reservations and existing barriers are not changed by this pass.

## Repeat independent assembly checks

```sh
godot --headless --path . --editor --import --quit
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_premade_asset_pass.gd -- --fresh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_premade_asset_pass.gd -- \
  --fresh res://examples/breakwater_r74/BreakwaterR74E02FurnitureQA.tscn
```

The tester can load both scenes separately with `--fresh`, or add the
preview's exact dressing children to the original native host without it.
Both check inherited static shapes and sample road shoulders,
pavement, crossing and junction columns to ensure that added dressing
doesn't replace the prior support there. Individual lane tests also
verify grounded supports, local collision, and protected geometry.
The contact checks do not simulate every possible trick or vehicle path.

[Passed checks](premade-asset-pass-native.json): 12,957 district assertions
and 12,817 E02 assertions using the two actual scene entries. Both preserved
all original static shapes (671 and 541) and all 11,525 road / 747 reserved
access probe columns per preview with zero measured floor drift. The
workshop [host comparison](b23-service-premade-native.json) is separate.
