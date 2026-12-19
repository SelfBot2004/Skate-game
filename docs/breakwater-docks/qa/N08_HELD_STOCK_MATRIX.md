# N08 widened stock test (both held previews)

The W6-B08 frontage cannot usefully extend into the protected PC24 or B08 access. This separate pass tests the playable stock controller's limits without laying pavement or altering the road collision. It runs both isolated closed preview scenes, never a combined claim that road or crossings connect.

Each ribbon receives 30 stock trials: lower/higher direction × lane offsets −1.70, 0, +1.70m × two approach speeds into the physical stops (2.24, 4.15m/s), two interior coasts (3.32, 4.82m/s), and one ordinary brake (4.82m/s). Existing strict support, wheel clearance, physical guard and release gates remain unchanged. A run may exit nonzero because any unchanged strict gate fails. It is not Android approval.

```sh
godot --headless --path . --script tests/n08_held_stock_matrix.gd -- res://examples/breakwater_r74/n08_west_shift/N08CrossingApproachesQA.tscn N08WestShiftApproach > /tmp/n08-north.log 2>&1
godot --headless --path . --script tests/n08_held_stock_matrix.gd -- res://examples/breakwater_r74/n08_j06/N08J06HeldApproachQA.tscn N08J06 > /tmp/n08-south.log 2>&1
python3 tools/breakwater_qa/n08_stock_matrix_summary.py /tmp/n08-north.log /tmp/n08-south.log
```

## Measured finding
North passed 21/30 strict; south passed 23/30. Both retained 12/12 physical stops. All 24 coast controls passed and no trial went off its exact asphalt; zero wheel ray misses or all-tire gaps. The sole wheel acceptance rejection (north, lower / 4.15m/s / +1.70m) stopped on its exact cap but returned seven full wheel-sampling frames against the unchanged minimum of eight.

The 43 strict floor-state flags split into 9 first-cap ticks, 4 pre-cap held-run flags, and 30 flags in interior brake trials. These 30 were *still on the approach side of* the station used to initiate braking (north 20, south 10); none was recorded on the post-threshold side. The nearest plotted brake-trial flag was 6.191m from a hard end on the north ribbon, 11.198m on the south. No brake trial had a side collision. Every floor flag still hit the respective exact asphalt body in the independent 3mm sweep; maximum travel was 1.1603mm. This classification uses recorded chainage and the stock target, not a new velocity/snap trace. It does not identify a material, triangulation, or controller defect by itself. Earliest useful follow-up is actual per-tick input and floor state on one known failing approach, compared to an opposite-direction matched control, rather than tuning global physics.

The south centre lower 2.24m/s control passed here but failed the previous four-case run: one flag and guard timing varied in the wider fixture sequence. The comparative JSON keeps the original outcomes and the observed changed fields separate; neither run is proof the intermittent loss is fixed.
