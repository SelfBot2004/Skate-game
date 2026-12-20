# B03 broad source wedge screen

OGR cut a large contiguous wedge out of the retained portions of actual
source faces 4411 and 4418, ending 5 mm before each face first meets the
true float32 apron footprint. The wedges themselves have zero intersection;
keeping the entire original faces instead would retain 0.050511 and
0.961184 m² of excluded floor. Face 4406 already has no cut.

The 2.195 and 10.498 m² wedges kept their source planes and were triangulated
apart from the remaining retained tails; no second owner was added. Final
float32 casting still leaves 5.99e-7 and 2.17e-8 m² of overlap respectively. The unchanged compact Godot probe rejected the
result: **0/11 exact centres**, including both named height and normal
mismatches. Not a full-host test or accepted geometry. Next alter the cut
topology rather than moving probes or retaining excluded portions.

Use the two Python commands in [N05_B03_NATIVE_EDGE_KERNEL.md](N05_B03_NATIVE_EDGE_KERNEL.md),
then:

```sh
/usr/bin/python3 -B "$q/n05_b03_protected_wedge.py" /tmp/b03-plan.json \
  "$q/n05-b03-full-source-export.json" /tmp/b03-repl.json >/tmp/b03-wedge.json
```

Repeat its Godot command with `/tmp/b03-wedge.json` in place of `/tmp/b03-repl.json`.
