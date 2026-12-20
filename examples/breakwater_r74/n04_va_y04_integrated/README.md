# N04 / VA-Y04 single-owner asphalt and path specimen (closed)

Open `N04VAY04HeldIntegratedQA.tscn` directly, not as a child of a map.
This isolated construction specimen combines the existing held T-grade with
the 1.80 m usable west footway detour around L-N04-03. It retains all 1,212
original T-grade triangles byte-for-byte and the seven already sampled,
native-clipped VA-Y04 driveway triangles. The two concrete ramp pieces land
flush on the original driveway profile. The crossing is the existing
asphalt, not a raised table, kerb or overlay collider. The combined floor
has one native concave shape; its six stop panels remain separate solids.

The OGR design proof screens the exported ramp triangles against the retained
driveway, T-grade and protected geometry. The original full-resolution
preflight still runs unchanged. The 22.970 m measured centre-line route
includes existing crossing asphalt and isolated approaches: **no new
district road or path metres are credited**. The open district still needs
a coordinated cut of the overlapping west verge, exact ties into both
existing N04 walk ends, and actual end-to-end rider/swept-path, drainage and
accessibility checks. The current gate, lighting, barriers and production
collision are not changed.

## Reproduce

```sh
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_walk.py --verify
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_walk.py --native --verify
godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/n04_va_y04_held_integration.gd
```

The pinned Godot 4.8 run passed 1,905 assertions: 926 new/retained floor
probes, 22 two-sided native flush seam pairs, all six caps hit from both
directions, zero introduced collision owners, and all 1,212 earlier road
faces unchanged. Maximum sampled floor deviation was 0.000552 mm;
maximum height difference across the two 6 mm-wide seam probes was
0.012965 mm. These are detached geometry results, not connected public
access or device/rider approval.
