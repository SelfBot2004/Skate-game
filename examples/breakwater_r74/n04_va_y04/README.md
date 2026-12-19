# N04 / VA-Y04: held grade specimen

This standalone test scene explores a T-shaped shared asphalt grade. It does
not add a road to Breakwater, release a junction, move a lamp or gate, replace
the existing previews, or update the staged road ledger. The 7 m N04 strip
uses both existing hard interfaces (s65 and s76); only s65–67.75 and s73.25–76
would be new if a coordinated whole-world integration later passes. Do not
install this mesh over existing terrain or the standalone s67.75–73.25 batch.

The proposed driveway strip is exactly 6 m at every cross-section: it follows
the existing VA-Y04 boundary lines, from the native workshop approach cap to
the N04 edge. Paving meets the old western asphalt at actual clipped macro
triangles, not the plan centreline elevations. At N04, seven actual old mesh
vertices at each terminal pin the full crown and width. The east half of the
road keeps the existing crown; C1 tapers on the west half locally bring the
driveway edge to grade. The combined asphalt uses one collision body and
three independently tested terminal panels. The original locked workshop gate
remains unmodified in its own fixture.

The kernel isolates the exact asphalt and stops only. It is not a validation
of the west sidewalk, crossings, drainage, sightlines, vehicle swept paths or
riding. The old full-width west verge would overlap the L-N04-03 lamp; the
next full terrain cut must engineer a continuous route clear of the lamp and
a dropped/single-grade driveway crossing without narrowing the 6 m corridor.
W3-06, K3-26 and the Y05 skate strip are outside this construction envelope.

## Rebuild and test

After importing project assets:

```sh
godot --headless --path . --disable-render-loop -s tests/n04_va_y04_source_witnesses.gd \
  | sed -n 's/^N04_OLD_NATIVE_PORTALS //p' | python -m json.tool \
  > examples/breakwater_r74/n04_va_y04/n04-source-portals.json
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_grade.py
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_grade.py --verify
godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/n04_va_y04_grade_kernel.gd
```

The plan script measures the exact emitted triangles/footprints and matches the
existing VA cut against the same authoritative macro cell breaklines. The
kernel independently verifies the old road-source triangles and the actual VA
approach clipping code before testing the new geometry.
