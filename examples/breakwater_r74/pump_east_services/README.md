# B11 east-gable services

Three new elevated fittings on the original **B11 Power and Pump House**:
a weatherproof feeder enclosure with drip lip, latch and readable inspection
plate; a covered tray with five saddles; and a hooded pair of dormant terminal
heads. They add no physical obstacles, electricity simulation, lamps, door
changes, or ground props. The already dressed north façade remains unchanged.
The feeder enclosure is a visual preview for asset-register item A289. The
saddles and raised inspection plate are not reported as clips or stickers.

The group is limited to the middle of the east gable, x ≈ 8, z 299.0–304.64.
Its lowest point is 2.409 m in world coordinates, and the deepest cover projects
289.3 mm. The south door is on a different wall and remains closed.

The two actual porcelain socket meshes reuse James Ray Cock's
[Poly Haven modular electricity poles kit](https://polyhaven.com/a/modular_electricity_poles),
CC0. [Pack06 derivative receipt](../../../art/bd04/plant_b26/pump-service-pole-parts.ASSET_SOURCE.json).
The hood, folds, labels and mounting geometry are original. There is no new
binary or runtime dependency.

Mount `PumpEastServices.tscn` at identity as a direct child of the guarded
Breakwater preview that carries `R71Architecture`. A transformed or wrong
host leaves the lane empty. Independent native QA:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_pump_east_services_gate.gd
```

Godot 4.8.0 official build `6b1d9928d`: [30 passing checks](../../../docs/breakwater-docks/qa/pump-east-services-native.json).
The real B11 wall supported all nine ray witnesses; all 25 south entrance
rays and the original architecture bodies remained unchanged. The gate
uses the real architecture alone, not the full district's riding or caps.
