# N04 / VA-Y04: exact s81 owner cells

The reviewed 1.8 m path between ramp 1 rows 12 and 29 is divided by
its existing four width bands on each of the 17 row intervals, yielding
68 source-shaped cells. Each has exterior and any interior rings for
its intersection with the actual mounted macro, Arm3 west feather or
Arm3 west footway. The three source owners are explicit: a later mount
can subtract each individual old owner exactly once and keep every
protected hard floor independent. In particular this is **not** the
rejected normal-offset feather, and cannot be substituted for a
collision mesh. Cells contain XZ only. The numerical unassigned area
is 0.000003102 m² at row 16, width band 2, and is deliberately unassigned:
a real mount must resolve it explicitly without double ownership.
The actual held source passed 247 checks, including the 10 locked-gate
and 12 outside-panel hits.

The checked-in export includes a separate portal-end grading coupon:
a 1.296 m strip fully inside the original Arm3 west footway, rows 24–29,
whose outside edges and endpoints are pinned to actual native source
heights. It preserves the full-width route coordinates and does not
pretend that a narrow coupon is a connected 1.8 m walk. Grade and
unsplit-rim mismatch are reported separately (4.8873% grade, up to
8.336 mm intended height correction, 0.0001474 mm source rim error,
108 mm clearance to the original footway boundary); the next native experiment
must split at original face edges where needed before using the coupon.
Neither option cuts into the kerb or opens the workshop gate.

This is mounted-source engineering evidence, not installation, rider
or device approval. No route credit or closures changed. Use a disposable
native export from the real held district; keep the raw source dump local.

```sh
N04_VA_MOUNTED_EXPORT=/tmp/n04-s81-owner-source.json \
  godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/n04_va_y04_mounted_cut_witness.gd
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_owner_cells.py \
  /tmp/n04-s81-owner-source.json --verify
```
