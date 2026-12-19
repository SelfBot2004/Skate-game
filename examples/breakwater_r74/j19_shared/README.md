# Closed J19 grade pad
Mount `BreakwaterJ19ClosedGradeQA.tscn` for an opt-in proof of the common J19 grade only. The three measured hard portals are E03 s69.75, E03 s89.50 and E05 s12.25. The imported five-region design stops 1.30 m short of each portal, outside the earlier formations. It does not connect to or move the earlier panels or add chainage to the surveyed road ledger.

One inherited macro terrain owner is retained. Its triangles are clipped at the exported footprint, and 3 local guards protect the grading witness. The tiny kerb-toe is not road pavement. The feather is an unwalkable edge transition, not a declared accessible route. Bypass, vehicle sweeps, drainage and opening approvals do not follow from this fixture.

Run from project root:
```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/j19_closed_grade_terrain_gate.gd
```
The paired native replay samples the pad geometry, checks for an overlaid old collision plane, and compares outside controls and original non-macro collision shapes against the unmodified HeavyRoadBatch preview. Other native panel/rider tests are separate.
