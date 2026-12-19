# Eastern batch route screen

Seven independently capped hard-surface candidates, 128.00 m of surveyed
chainage across E01–E05. Each has the full registered asphalt width and
one 1.8 m footway; the opposite side is a narrow maintenance edge, not
a second accessible sidewalk. All cuts use an additional 1.25 m feather
at each end; feathers, gaps, and existing opt-in links are not mileage.
Positive lateral offset is the plan's left-hand side for rising chainage.

These are not network connections, route openings, or stock-rider
acceptance. E02's 52–145 m trial was explicitly excluded as already
developed. E03 was shortened to 253.50 m and E05 inset to 158.25–170.50 m
because the actual inherited E02 formation / caps reduced clearances.
E02Lower was shortened to 17.00 m so its cut clears E02Upper by approximately
0.535 m; station separation alone was misleading around the curve.
J16, J17, J18, PC05, PC32, PC33, and the other junctions and
pedestrian reservations remain untouched.

Reproduce the baseline footprint and design screen from the project root:

```sh
godot --headless --editor --import
EAST_BASELINE_NATIVE=/tmp/east-pass4.json \
  godot --headless -s tests/east_baseline_footprints_dump.gd
E02_JOIN_FOOTPRINT=/tmp/east-existing-e02.json \
  godot --headless -s tests/e02_wst15_join_trial.gd
/usr/bin/python3 tools/breakwater_qa/east_batch_footprints.py \
  --prior /tmp/east-pass4.json --opt-in-e02 /tmp/east-existing-e02.json
```

The OGR check covers the registered feature geometries, prior native cut
and cap polygons, and 670 existing Pass 2–4 prop mesh envelopes.
It also checks every pair of new formation and cap polygons. Designs
are evaluated using the Hermite plan alignment; with `--native` it
instead uses the supplied engine-generated cut and cap polygons.
Godot's batch geometry, riding and closure tests remain separate gates.
