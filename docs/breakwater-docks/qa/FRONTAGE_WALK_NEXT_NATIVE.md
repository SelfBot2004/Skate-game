# Two capped building approaches

Mounted on the full R7.4 closed-review host in `examples/breakwater_r74/frontage_walk_next/FrontageWalkNextQA.tscn`. The isolated leaves add 14.75 m of surveyed footway, 2.00 m clear. Neither building threshold is connected and no named crossings open.

| Path | Chainage (m) | Verified (m) | Closest reserved footprint (m) |
| --- | --- | --- | --- |
| ACC-B25 | 10.00–17.50 | 7.50 | 0.413821 B25 |
| ACC-B07 | 0.50–7.75 | 7.25 | 0.500000 B07 |

GDAL/OGR screened 2,320 guards per leaf. The fixed-60 Hz Godot 4.8.stable.official.6b1d9928d gate passed 1,871 checks with zero errors, including actual deck, kerb and all four cap panels from both directions. The 80 old road hold footprints, 120 exact road hits, and 482 exact side, approach and existing deck hits were retained. Three previous frontage leaves and both W6-B03 leaves account for 360 of those exact hits; their cap bodies remain mounted. No new road credit, stock-skater or Android approval, game scene or APK changes.

```sh
/usr/bin/python3 tools/breakwater_qa/frontage_walk_next_screen.py
godot --headless --path . --fixed-fps 60 --disable-render-loop -s tests/frontage_walk_next_gate.gd
```
