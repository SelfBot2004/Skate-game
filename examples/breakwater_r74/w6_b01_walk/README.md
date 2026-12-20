# W6-B01 gatehouse approach, closed interiors

The opt-in fixture adds two original straight sections on X −327 m:
Z −69.75 to −61.50 (8.25 m) and Z −58.50 to −50.50 (8.00 m).
The equivalent plan chainages are 18.158040093–26.408040093 m and
29.408040093–37.408040093 m, including the survey approach to Z −80 m.
Each has a 2 m clear jointed concrete deck, 0.16 m physical kerbs on
each side and two physical barriers. The gap, gatehouse threshold,
public gate footway, J01 and PC38 are not joined or opened.

OGR/GDAL screens the full kerb footprints against 902 reservations.
Minimum separation is 0.494212 m to J01, 0.549326 m to PC38, 13.275714 m
to the W6-GATE public arrival line and 16.207737 m to ACC-B01. The
untrimmed straight run intersects unrelated reservations and is withheld.

The native fixture keeps the exact N08 host and all 80 of its physical
road caps. It takes before/after approach, exterior and old carriageway
samples, compares road cap footprints and the closed B01 west leaf, and
tests both new decks, kerbs and four local barriers. No road mesh,
rider, route permission, rendered quality or APK changes.

From the imported project with pinned Godot 4.8.6b1d9928d:

```sh
/usr/bin/python3 tools/breakwater_qa/w6_b01_walk_screen.py --verify
godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/w6_b01_walk_gate.gd
```
