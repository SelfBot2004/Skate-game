# J19 east: exact crown-edge contact diagnostic

The full-host downward contact at tick 63 sits on the shared packed
edge of valid upward pad faces 4463 and 4466. The neighboring welded
edge of face 4464 is 0.275 mm away. GDAL finds no projected overlap
among the three local pad triangles. The measured 177.296° solver
normal is not a literal face normal; locating the edge does not prove
why the full solver classified that contact.

In the separate six-run compact test, all three stock outward
floor flags match the full host exactly in tick and XYZ. All three
experimental broad-force runs clear the strict compact gate without
a down-facing event. The explicit **shallow** variant, used in the full
host to protect crest release, passes only two of three: the centre
reproduces the full-host down-facing slide exactly, including tick,
contact XYZ, normal and collider name. Neither variant is promoted.
Neither the stock controller nor the production pad changed.

From a disposable warmed checkout, generate the temporary variant
as in J19_FOCUSED_SOLVER_TELEMETRY.md, then:
```sh
E03_NORMAL_MODE=normal_load_shallow_witness \
 godot --headless --path . --disable-render-loop --fixed-fps 60 \
 -s tests/j19_east_edge_compact.gd |
 sed -n 's/^J19_EDGE_COMPACT //p' >/tmp/j19-east-shallow.json
E03_NORMAL_MODE=normal_load \
 godot --headless --path . --disable-render-loop --fixed-fps 60 \
 -s tests/j19_east_edge_compact.gd |
 sed -n 's/^J19_EDGE_COMPACT //p' >/tmp/j19-east-broad.json
/usr/bin/python3 -B tools/breakwater_qa/j19_east_edge_replay.py \
 --shallow /tmp/j19-east-shallow.json --broad /tmp/j19-east-broad.json
```
No new mileage or approvals.
