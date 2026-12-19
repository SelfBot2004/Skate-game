# B26 isolated pump inspection equipment

This set dresses the small **B26 Historic Hydraulic Pump House**
service pocket east/south of the masonry footprint, separate from its
heritage entrance and viewing corridor. It is a non-live inspection
display: a feeder demonstration mast with mounted equipment, a spare
termination mast, and an isolated test cabinet. There is no cable across
any route, electrical simulation, power connection, or building change.

Two masts reuse nine visible Pack06 component instances. Their simple
cylindrical pole proxies, attached hardware boxes and level plinth tops
have native collision. The cabinet and support details are original
game scenery. Each footing is contoured to its own four measured corners
and includes a 15 mm toe overlap into the underlying slope, with nine
checked native ground columns. No terrain or access was cut or opened.
The existing B26 bounds, guarded district host, untouched staff approach,
and native ground are required before the placement appears.

The authored footprint is separated from the B26 building by at least
4.723 m, ACC-B26 by 8.519 m, W403 by 7.700 m, W404 by 16.820 m, and RL01
by 26.671 m in the R7.1 plan screen. These are game-map separations,
not real electrical or structural limits.

## Premade source

[Modular Electricity Poles](https://polyhaven.com/a/modular_electricity_poles),
James Ray Cock, [Poly Haven CC0](https://polyhaven.com/license), acquired
in Library Pack06 Industrial Utilities and Lighting. The [receipt](../../../art/bd04/plant_b26/pump-service-pole-parts.ASSET_SOURCE.json)
records original verified source hashes and the derivative. Five kit
parts were selected and recentered; source geometry/UVs are unchanged,
and diffuse/normal/ARM maps are embedded at 768 px maximum. This is a
selective runtime derivative, not a duplicate of the full modular kit.

B26IsolatedElectrical.tscn is the direct identity child for the Pass3
or Pass4 closed review. B26IsolatedElectricalQA.tscn is its standalone
Pass3-based preview. Neither is a new entry in the playable game.

After native Godot import, run:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/b26_isolated_electrical_gate.gd
```
