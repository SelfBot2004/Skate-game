# W6-P01 tee: exclude the surveyed direct extension

The east branch cannot extend directly from the B01 kerb on its surveyed
z = −60 axis. A 2.32 m hard footprint (2.00 m clear plus two 160 mm kerbs) at
x = −325, only 0.84 m beyond the kerb, has just 0.279 m to ENV-FT02 and 0.369 m
to the separately registered R74:FT02 polygon. Both fail the 0.40 m criterion.
The full approved-plan reach, ending at x = −319, intersects R74-link:FT02
and P01, which this screen treats as protected, not as approved shared paving.

Monotone bisection of the nested rectangles brackets the ENV-FT02 limit
at x ≈ −325.13219524: **at most 0.708 m** before this guard alone fails.
This is an upper bound, not a minimum buildable length or a reason to add a
stub. The probe preserves three separate source namespaces (reservations,
traffic holds, and survey physical footprints) so repeated IDs cannot hide
a distinct guard. No longer straight branch on the registered axis is
available; a controlled shared-grade design or revised alignment needs
separate authority and native verification.

```sh
/usr/bin/python3 -B tools/breakwater_qa/w6_p01_tee_hold_probe.py
```

See [exact plan-only results](w6-p01-tee-hold-probe.json). This does not change
the verified 19.25 m B01 held floor, its four panels, the gatehouse door, the
survey or the playable map. No new metres or native route approval.
