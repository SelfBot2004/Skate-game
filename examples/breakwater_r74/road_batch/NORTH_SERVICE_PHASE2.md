# Follow-up: four isolated freight service strips

Open `NorthServiceRoadBatchQA.tscn` for the additive QA comparison. The first road-batch scene still reads exactly its original manifests: the optional `north_service_phase2.json` filename deliberately does not match its auto-discovery suffix. The follow-up mounts the same prior five manifests before the added four rows, keeps one terrain owner and uses the existing physical terminal kit.

| Road | Hard chainage | Addition | Protected control |
| --- | --- | ---: | --- |
| N01 | 37.00–44.50 m | 7.50 m | PC38 public arrival crossing approach, 0.789 m past the buffered limit |
| N02 | 347.50–355.25 m | 7.75 m | K3-20 separate Basin–South Quay link, 0.460 m clearance |
| N02 | 378.00–384.25 m | 6.25 m | K3-20 separate Basin–South Quay link, 0.459 m clearance |
| N03 | 277.75–286.75 m | 9.00 m | P03 dispatch access strip, 0.443 m clearance; not truck parking |

Each ribbon keeps the surveyed 7.30 m carriageway with existing crown, kerb, 180 mm paved maintenance shoulder and a tapered side tie. These are bounded freight test strips, not a pedestrian substitute: no new footway, no change to the separately routed links, no crossing or junction weld, and no change to live/default play. No drainage or road opening inferred.

The reproducible planning screen requires ≥0.40 m separation from the tested guard set, ≥0.50 m clear of shoreline, valid raster cells under the complete 1.25 m terminal feathers, and non-overlap with all earlier batch formations. These four add 30.50 m; the maximum longitudinal centreline grade across the authored survey segments in the four formations is 0.44%.

```sh
/usr/bin/python3 tools/breakwater_qa/north_service_road_batch.py --verify
godot --headless --path . --script tests/north_service_road_batch_gate.gd
godot --headless --path . --script tests/breakwater_r74_road_batch_holds_gate.gd -- res://examples/breakwater_r74/road_batch/NorthServiceRoadBatchQA.tscn
```
