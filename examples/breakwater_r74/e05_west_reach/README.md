# Closed E05 west guarded reach

Open `E05WestGuardedReachQA.tscn` directly in Godot. It is an opt-in
engineering preview, not a change to the playable map. The E05 west
fixture previously covered hard station s12.25–27.75. This version
adds s10–12.25 and s27.75–31: **5.50 m of new surveyed chainage**, for
a continuous 21.00 m of closed hard ground. Standard 7.00 m asphalt,
both 1.80 m footways, raised kerbs and the surveyed profile stay in
place. The old internal end screens are replaced with two physical
screens near the new ends. J19, PC18, RT18 and the E03 corridor are not
opened or displaced.

Reproduce from the project root after normal Godot asset import:

```sh
E05_WEST_GUARDED_FOOTPRINT=/tmp/e05-west-reach.json \
  godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/e05_west_guarded_reach_gate.gd
/usr/bin/python3 tools/breakwater_qa/e05_west_reach_footprints.py /tmp/e05-west-reach.json
```

Measure only the two genuinely unbuilt intervals. The old hard triangle
test is exact; the original short feathers at the old ends are replaced,
not counted. The OGR audit measures the emitted formation, physical
asphalt triangles and terminal panel footprints against the mapped
protected areas. Neither the geometry gate nor footprints imply rider,
device, traffic, drainage or real-world highway approval.
