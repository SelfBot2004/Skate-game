# W3-10 expanded west and east leaves: rejected

In a separate scratch opt-in, the pinned Godot 4.8.official.6b1d9928d test
added two candidate specs to the existing W3-10 preview without editing that
preview. West hard limits were s49.1066017–60.6066017, east
s139.4570053–146.4570053 (11.5 m and 7 m respectively). The normal constructor
also adds 1 m end blends and .25 m side ties; the preliminary hard-leaf
screen is not a formation or release gate.

Both candidate formations failed the existing constructor's
“malformed or intersects earlier native road” guard; the diagnostic does
not distinguish those two underlying conditions. No new slab was emitted.
All 123 old road support controls passed; the three old footway sectors
still emitted 25.25 m, but the **trial** correctly did not arm any footway
closures after layout rejection. The unchanged published preview still has
its own original closures. The result was eight assertions in 2,487 checks
and exit 1, with zero new verified metres. Do not install this patch.

To reproduce in a scratch checkout, apply the reproducer patch and run:

```sh
EAST_WALK_ENTRY=res://examples/breakwater_r74/w3_10_quay_next/W310QuayNextQA.tscn \
EAST_WALK_FOOTPRINT=/tmp/w310-try.json \
godot --headless --disable-render-loop --fixed-fps 60 --script tests/east_footway_gate.gd
```

Reproducible native witness: [JSON](w3-10-extra-leaf-native-rejection.json).
