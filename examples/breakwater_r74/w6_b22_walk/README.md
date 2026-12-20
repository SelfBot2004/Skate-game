# W6-B22 east quay work frontage

One physically capped, 28.5 m straight interior of the East quay transit
shed entrance route. The original route centreline is unchanged at
X 52.5–81 m, Z −2 m. It has a 2 m clear jointed concrete deck, 0.16 m
physical kerbs either side, and two QA barriers. There is no apron or
pavement under the unbuilt west elbow, B22 doorway, CV11 stunt or J17.

OGR/GDAL screens the exact 66.12 m² footprint with kerbs against the
R7.1/R7.2/R7.4 reservations. The nearest unrelated reserve is CV11 at
0.59477 m; J17 is 5.105799 m away. The untrimmed X 51–89 m control fails
the K3-05 and CV11 checks. No other circulation reservations are exempt.

The closed `W6B22QuayFootwayQA.tscn` uses the N08 native district host
with the existing 80 road holds. It attaches to the original macro floor
only, follows native survey heights and adds no road or crossing.
The QA detaches the new walk before sampling original cap footprints
and unchanged approaches, then checks real deck, kerbs and both local
barriers after mounting. No plug-ins are needed at runtime.

From the imported project and pinned Godot 4.8.6b1d9928d:

```sh
/usr/bin/python3 tools/breakwater_qa/w6_b22_walk_screen.py --verify
godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/w6_b22_walk_gate.gd
```

This is not a continuous B22 access route, stock-rider approval, or
Android verification.
