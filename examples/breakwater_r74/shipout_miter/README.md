# Ship Out closed miter review

This opt-in scene mounts the exact W306 fixture and the unchanged W307 fixture together, filling their surveyed corner with the original 2.50 m concrete width plus two 160 mm kerbs. It does not remove any original panel or duplicate vertical end faces. W306 remains credited for only 6.75 m, W307 for 10.75 m. The 4.02051 m infill along the two survey legs is explicitly **trapped and not credited**: the two interior cross-width panels remain where they were, and the two outer ones remain as well. No road, walking or riding route is opened.

GDAL/OGR measured an 18.434949-degree turn, 11.337838 m² candidate deck, zero overlapping area with either prior deck, and 0.160 m between each original interior closure panel and the new deck. The new footprint stays at least 6.812 m from K3-24/K3-25/K3-26 and 1.854 m from LB19. Its crossfall is the original +1.2% along each trim, with corresponding offsets carried through the intermediate miter row. The splice borrows real endpoint vertices and places no walls on the shared cut lines. Full stem/kerb volumes do not overlap in the plan. Testing does not certify skating, pedestrian accessibility or traffic.

Fallback for subsequent substantial isolated work: candidate K3-24 chainage 26.50–38.25 (11.75 m), all 3.50 m width plus 0.16 m kerbs, an independently clear 44.885 m² footprint; closest B08 at 3.217 m, PC26 27.720 m. Design guards would be centred at chainages 26.72 and 38.03, both within the footprint (see plan witness). Not constructed or credited here.

## Reproduce

```sh
/usr/bin/python3 tools/breakwater_qa/shipout_miter_screen.py --verify
godot --headless --path . --fixed-fps 60 --disable-render-loop -s tests/shipout_miter_gate.gd
godot --headless --path . --fixed-fps 60 --disable-render-loop -s tests/shipout_miter_gate.gd -- --full-host
```

[Native evidence](../../../docs/breakwater-docks/qa/shipout-miter-native.json) is the pinned Godot 4.8 fixed-60 authoritative macro plus exact approaches fixture: 415 assertions, 204 new deck/kerb contacts, 24 bilateral seam rays with distinct owners, 68 outside macro rays and 112 bilateral cap hits across the original four panels. Maximum between-row floor discrepancy was 0.0048 mm. The narrow fixture does not include the inherited road closures; use the explicit full-host mode to check all 80.

The [full inherited host](../../../docs/breakwater-docks/qa/shipout-miter-full-host.json) passed all 416 assertions, retained 80 inherited road closures and confirmed all four existing path panels via 112 bilateral cap rays. Keep the panels installed and the infill uncredited.
