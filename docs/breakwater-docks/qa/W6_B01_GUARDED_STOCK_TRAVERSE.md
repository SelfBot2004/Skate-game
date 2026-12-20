# B01 gatehouse: both seams rode cleanly in an isolated test

The unchanged stock skater covered 13.064 m southbound and 13.072 m
northbound across both interior seams of the existing 19.25 m joined
floor. The 13.25 m target window stops short of the end panels. There
were no floor losses or wrong deck owners in 967 sampled ticks at 60 Hz.
The skater stayed within 28 mm of the centre line at a peak of 1.68 m/s.

The same [guarded runner used for K7](K702_GUARDED_STOCK_TRAVERSE.md)
tested both replacement outside stops before temporarily disabling the two
inside panels. The two original outside panels stayed active, and the B01
door ray stayed identical before, during, and after the run. All four exact
original panel states and physical hit signatures were restored before
the temporary closures were removed. The original 80 road holds are
unchanged. No edits were made to the playable map, rider, or scene resources.

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/k702_guarded_stock_traverse.gd -- w6-b01
```

[184 engine checks, zero failures](w6-b01-guarded-stock-traverse.json).
This is closed-preview low-speed skate evidence, not proof of a wider
walking route, the [blocked east tee](W6_P01_TEE_HOLD_PROBE.md), or phone
performance. It adds no mileage.
