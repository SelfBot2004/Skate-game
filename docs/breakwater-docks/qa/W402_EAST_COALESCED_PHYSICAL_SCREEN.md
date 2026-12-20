# W402 held east mouth: exact local coalescing screen

Basis: e07adcdb9314ca2efa30e6a543cf4e38c9bdd64b. This tests whether dissolving just the internal **actual emitted** original atlas edges among faces 19070–19072 is sufficient, without altering the authored two-pin mouth, prior toe, hard pavement, old caps, or the separately proven 19073 collar fixture.

For all seven nonempty subsets, union their original physical projected triangles *before* the unchanged exact subtraction. Constrained-triangulate the retained footprint as one owner and cast XZ to binary32. Compare remainder coverage in both directions and both boundary differences without tolerance. No group passes. The three-face group gives 64 noncollapsed projected triangles with 8.367076922039928e-6 m² missing and 6.876004950311768e-6 m² extra. The small side return alone (19071+19072) gives four triangles with 2.6961364349846277e-6 m² missing and 4.264345632821185e-6 m² extra. Neither existing geometry nor the authored cutter changed. No 3D cutoff, native backend, or gameplay acceptance inferred.

Reproduce in a disposable checkout following W402_EAST_PHYSICAL_SOURCE_CONFORMING_SCREEN.md to recover original JSON and pinned V3. Run:

```sh
/usr/bin/python3 -B tools/breakwater_qa/w402_east_coalesced_physical_screen.py \
 /tmp/w402-original.json /tmp/w402-east-v3.json \
 docs/breakwater-docks/qa/w402-exact-v3-two-pin.json
```

This rules out dissolving just the internal edges of these three in the frozen exterior cut. A different authored shared boundary is required; do not claim any open or connected mileage or modify an original stop.
