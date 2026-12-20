# Three independently capped frontage walks

Mounted in the full R7.4 closed-review host in `examples/breakwater_r74/frontage_walk_batch/FrontageWalkBatchQA.tscn`. Added 27.75 m of new, 2.00 m clear width footway along surveyed straight sections. Existing road and footway scenes are unchanged. These decks are not connected routes: workshop/warehouse threshold ties, parking connections and named crossings remain pending.

| Path | Chainage (m) | Verified (m) | Closest plan hold (m) |
| --- | --- | --- | --- |
| ACC-B24 | 1.00–11.25 | 10.25 | 0.469158 B24 |
| ACC-B19 | 1.25–10.25 | 9.00 | 0.574767 W3-08 |
| W6-P04 | 25.00–33.50 | 8.50 | 0.500000 PC51/W6-P02 |

The offline GDAL/OGR screen covers 2,320 reservations or protected witnesses per footprint and matches each scene leaf to the authoritative survey. The inherited jointed concrete/kerb builder checks native substrate and longitudinal grade before placing any deck; both cap panels remain mounted per leaf. The fixed-60 Hz Godot 4.8.stable.official.6b1d9928d gate passed 2,580 checks with zero errors, including all three deck/kerb grids, all six panels from both directions, all 80 inherited road hold footprints, 120 exact prior road hits and 306 exact side/approach and inherited W6-B03 hits. No new road credit, stock-skater/phone approval, playable map or APK change.

```sh
/usr/bin/python3 tools/breakwater_qa/frontage_walk_batch_screen.py
godot --headless --path . --fixed-fps 60 --disable-render-loop -s tests/frontage_walk_batch_gate.gd
```
