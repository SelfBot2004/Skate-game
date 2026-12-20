# N05/B03: protected misses are outside the trial cut

Replay the exact [curved apron plan](N05_B03_CURVED_APRON_TRIAL.md)
against the archived native mismatches:

```sh
/usr/bin/python3 docs/breakwater-docks/qa/n05_b03_ogr_protected_failure_audit.py
```

The [OGR evidence](n05-b03-ogr-protected-failure-audit.json)
places all thirteen failed witnesses outside the proposed cut. The
previously supported point that went empty is exactly 7 mm outside.
Nine points, 0.404–2.445 m outside the cut, mostly retain height within
0.002 mm but have roughly 0.0002 component shifts in their normals.
This is not explained by an apron overlapping a slightly misplaced
reserve edge. It does not identify the failing face or prove what
caused the native changes.

The trial cut comprises 139 cells with a shortest projected edge of
about 0.199 mm. The current gate repeatedly clips each old triangle
against those cells. For the next native diagnostic, compare the
original and cut-only floor at these thirteen exact columns with no
apron installed. Log the hit's tile/shape and the still-uncaptured
residual centre coordinates. Then evaluate subtracting the *union*
once from each affected source face offline, using local coordinates,
lifting generated vertices onto that face's exact plane, preserving
untouched triangles byte-for-byte, and sharing the split points along
source-face boundaries. Keep the existing height and normal tolerances;
do not change the reserve, add a larger setback, or open any route.
