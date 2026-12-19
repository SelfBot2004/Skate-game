# Breakwater Docks: fourth planned asset pass

The asset pass fills several distinct workplaces instead of repeating the
same props. Each lane is tied to a named area in the surveyed masterplan.

| Area | Opt-in preview addition |
|---|---|
| Y41 rail transfer platform | Five single-tier container consignments, 17 pallets in seven handling buffers, and two twistlock storage bins. The rail-front band, staff approach, canopy reserve and Y42 clear space stay clear. |
| B02 and B09 | Two different waiting pockets, each with one timber-and-steel seat and one standing bin. These aren't picnic-table or building-access approvals. |
| B26 historic pump house | Two isolated electrical inspection masts made from nine premade parts, plus a separate test cabinet. There are no live lines or connections. |
| Y44 marine repair terrace | An out-of-water RIB in a blocked cradle, with an adjacent cart, crate and repair tools. Nothing launches, operates or opens the work area. |
| H01 | Original 7.5 m high × 12 m wide smooth quarterpipe prototype, a fitted 19 m approach and separate ride collision; not the full H01 hero or an open deck. |
| N05 campus service verge | Two inspection covers, two covered drain channels and one bin on the separate N05 preview. The channels and covers are visual castings, not functioning drainage. |

Open `res://examples/breakwater_r74/BreakwaterR74PremadePass4QA.tscn`
for the combined preview. N05 has its own
`res://examples/breakwater_r74/BreakwaterR74N05CampusFurnitureQA.tscn`
with the real N05 carriageway, footways and caps; don't add its terrain
to the combined scene. The game's default scene isn't changed.

## Native checks

[Combined Godot evidence](premade-pass4-native.json): 13,133 assertions,
844 unchanged inherited shapes and 12,272 unchanged road and access
columns, with zero height drift. The five combined lanes add 54 static
collision shapes.

- [Y41](rail-platform-asset-native.json): 315 checks; 24 placed models in
  14 groups, with no change to the kept-clear strips or previous freight bays.
- [B02/B09](arrival-pause-pockets.json): 47 native checks and 851
  protected footprints; four independently supported props.
- [B26](b26-isolated-electrical-native.json): all 3,306 protected
  route/rail columns and 14 outer caps match the baseline.
- [Y44](marine-repair-terrace.json): 1,017 checks, five licensed model
  instances, no changes to 108 existing aisle controls.
- [H01](h01-quarter-trial-native.json): 2,496 native checks and 12/12
  stock-rider trials, including three ollie landings; zero ground-ray misses.
- [N05](n05-campus-furniture-native.json): 882 checks, both original
  caps and 205 road/path rays unchanged, one new solid bin.

Reproduce the district comparison from the project root:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_premade_asset_pass.gd -- \
  res://examples/breakwater_r74/BreakwaterR74PremadePass4QA.tscn \
  --against=res://examples/breakwater_r74/BreakwaterR74PremadePass3QA.tscn \
  --mount=Pass4Rail --mount=Pass4Arrival --mount=Pass4Pump \
  --mount=Pass4Quarter --mount=Pass4MarineRepair
```

The first-time Godot editor import must complete before running the
tests. Source and modification records sit next to the new assets.
See the [asset checklist](ASSET_PLAN_COVERAGE.md) for exact register
matches. Adjacent staging equipment isn't counted as the intended item
when it serves the same use but isn't the same asset type. No traffic,
road openings, Android benchmark or release is implied by this preview.
