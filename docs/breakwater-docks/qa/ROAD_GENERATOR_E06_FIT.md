# Breakwater road tool fit: E06

Road Generator 0.9.5 ran in a separate Godot Compatibility project from the
[pinned MIT source](https://github.com/TheDuckCow/godot-road-generator/tree/7cbefde04e57a84499c5d8ba636c9cb4fd7d22c0).
It built six collision-backed segments using the existing E06 workshop
approach's surveyed 5.5 m width and seven native centreline stations. The
test compared to 441 collision hits from the actual capped workshop preview,
not another hand-built reference mesh.

| Sample | Two lanes | With 1.96 m added shoulder each side |
|---|---:|---:|
| Centreline, worst height error, 49 samples | 0.54 mm | 0.54 mm |
| Off-centre carriageway, worst height error, 294 samples | 52.45 mm | 52.45 mm |
| Footways, 98 samples | 98 misses; no footway requested in this arm | All hit, up to 84.75 mm wrong |

The plain generated surface and shoulder proxy are **not drop-in replacements**
for the native crown, raised kerbs or footways. Use the extension in scratch
for visual layout guides only; do not use its generated collision in the
dockyard. A custom profile, adapter or mesh may be possible but was not tested.
Neither trial ran the player controller or an Android device.

GDAL/OGR 3.10.3 also screened all 22 surveyed road alignments against 855 registered
features and the current unique-length ledger. At the existing 0.4 m screening
clearance, there were **zero independent qualifying gaps at least 8 m**. Relaxing
only the minimum candidate length to 1 m returned 12 alternative entries
(not additive), the longest 3.50 m. This is not a claim that the other road
can never be built: priority moves to **engineered joins on a single collision
surface**, not laying independent strips across reserved junctions or crossings.

## Replay the measurements

1. Import the SkateLab source at the evidence's exact base in Godot 4.8.
2. Create a separate ordinary Godot project with Compatibility renderer.
   Extract the official archive **after** matching the SHA-256 in
   [the setup lock](../../../tools/REMAINING_PLUGIN_BATCH_LOCK.json) and place only
   its `addons/road-generator` folder inside that test project. Do not install it
   in SkateLab or enable it in a released project.
3. Run the native export from the SkateLab root, then copy the probe to the
   sandbox and import the sandbox project. Run both cases there.

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tools/breakwater_qa/road_generator_native_extract.gd -- "$SANDBOX/e06-survey.json"
cp tools/breakwater_qa/road_generator_survey_probe.gd "$SANDBOX/"
godot --headless --editor --import --path "$SANDBOX"
godot --headless --disable-render-loop --fixed-fps 60 --path "$SANDBOX" \
  -s road_generator_survey_probe.gd -- res://e06-survey.json
godot --headless --disable-render-loop --fixed-fps 60 --path "$SANDBOX" \
  -s road_generator_survey_probe.gd -- res://e06-survey.json --shoulder-proxy
/usr/bin/python3 tools/breakwater_qa/live_road_opportunities.py --minimum-length 8
```

[Numeric evidence](road-generator-e06-fit.json). Runtime plugin packages and
generated collision geometry are not included in the repository.
