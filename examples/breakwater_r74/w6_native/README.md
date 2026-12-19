# Isolated W6 native exact-boundary proof

The 15,094-check native Godot gate now passes: original 14,965 checks
unchanged plus the 129 requested 5 µm-decrement microrays (43 distinct
single precision XZ positions) across the previous failure. Zero empty
or double-covered positions in the integrated grid and microray probes.
Maximum measured north seam height difference 0.678 mm. This remains
an isolated closed test scene, not a released map.

Root cause independently reproduced in Q08: the W6 render-derived collider
displaced vertices by up to roughly 0.031 mm at the defect relative to the
adjacent feather edge (collision face dump). Direct source triangle
assignment to ConcavePolygonShape3D preserves those 483 W6 and 1,176
E01-band faces. This alone fixed the original grid point, but a stronger
5 µm scan still saw one no-hit float coordinate. Use the same near-origin
frame (-130,0,-42) for the W6 surfaces and feather, and project only
feather vertices within 0.11 mm of the source W6 boundary directly onto
that same local boundary. 174 triangle vertex occurrences aligned, max
adjustment 0.03815 mm. W6/B03 geometry, approved E01 carriageway and kerb
collider faces, and the terrain cut are unchanged.

Run in the root of this private checkpoint checkout:

    godot --headless --editor --import --path . --quit
    godot --headless --path . --script res://examples/breakwater_r74/w6_native/closed_gate.gd
    godot --headless --path . --script res://examples/breakwater_r74/w6_native/precise_point.gd

No weakening of grid/seam checks, action on GitHub, public/live scene
placement, PC02/traffic opening, APK or device performance claim. W6 remains
held at the previous proposed 8.965% maximum face grade; finishing grade
and drainage and independent board/walking/access operation are separate.
