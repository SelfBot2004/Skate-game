# N08 geometry-only follow-up at ordinary stock floor flags

Runs against the same independent closed north and south scenes as the wider stock matrix, but **constructs no rider at all**. The 30 source poses are the ordinary floor-state flags occurring during approach to the segment’s brake trigger, not at either cap and not after braking was commanded. The exact recorded XZ point plus a 16cm local grid are compared to same-lane grids ±0.50m in station. Each primary ray checks the exact native asphalt body and analytic height; a subset excludes that one body and checks for any co-located or higher substitute. The test also records native triangle IDs and normals and confirms each fixture still holds both ends. The planar controls are geometry controls, not substitute passing stock runs.

```sh
godot --headless --path . --script tests/n08_lower_support_owner.gd -- north
godot --headless --path . --script tests/n08_lower_support_owner.gd -- south
```

This check can distinguish missing or misowned physical support from a stock floor-state issue. It cannot distinguish solver contacts, support snap timing, rider input or interactions during player movement. It does not relax any failed strict gate or open an N08 crossing.
