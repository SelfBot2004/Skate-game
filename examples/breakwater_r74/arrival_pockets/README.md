# B02 and B09 arrival pause pockets

Two small, different lay-bys, rather than a repeating line of pavement furniture.

- **B02 port administration:** timber and steel waiting seat and a standing litter bin around the east side of reception. They are not on the main door axis or in a parking bay.
- **B09 harbour control annex:** offset bench and bin facing outward on the west side. This is a staff pause point, not an implied public access path, emergency route or replacement for P75.

The two benches use [Modular Street Seating by Stuart Attenborrow, Poly Haven](https://polyhaven.com/a/modular_street_seating), CC0, acquired Pack 07. Only the authored backed-seat modules required to build one usable straight seat were selected; loose connectors and the alternate seating variant were omitted. The existing Pack 07 [Metal Trash Can by GurJas Studios](../../../art/bd04/roadside/service_verges/CREDITS.md) is reused for both A141 bins. The timber-backed bench is not claimed as the A131 picnic bench assembly.

Each set is mounted on four separately sampled native prop locations with a low concrete plate. Primary geometry must accept all nine height samples per prop, clear steep/variable grade, and use the existing macro collision owner. Solid placement envelopes intentionally do not make a new trick/snapping target. No terrain rewrite, doors, crossing changes, traffic, Android APK or default scene changes.

Standalone review: `res://examples/breakwater_r74/BreakwaterR74ArrivalPocketsQA.tscn`, extending Pass 3. Combined handoff mount: `ArrivalPausePockets.tscn` as a direct identity child of the Pass 4 world next to `R74Terrain`. The fixture fails closed if its inherited collision, grade or transform requirements are not met.

```sh
godot --headless --editor --import --path . --quit
godot --headless --path . --script res://tests/arrival_pause_pockets_gate.gd > /tmp/arrival.log
/usr/bin/python3 tools/breakwater_qa/arrival_pause_footprint.py /tmp/arrival.log --verify
```
