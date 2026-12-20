# E05/PC18 outer feather and crossing owner screen

**Update:** The old kerb scan clipped both openings. Use the
[corrected native grade kernel](E05_PC18_GRADE_KERNEL.md) for the
full kerb aperture and its shorter recovery; the wider trial was rejected.

The prior full-width proposal reached the K3-07 hold. A smooth, one-sided
cubic taper on the negative authored offset from s44.233 to s48.505,
with 0.39 m maximum reduction, gives 0.100570 m plan clearance and zero
overlap (previously 0.077039 m²). It removes 0.833040 m² of outer
formation, leaving at least 0.26 m of that feather. GDAL found no loss of
the 7 m asphalt, 160 mm kerbs or dual 1.8 m path footprint. None of 774
guards gains any overlapping area. The taper starts well beyond the
existing s31 cap, which this offline check neither mounts nor edits.

The road/kerb master alone should own the 49.951738 m² shared K3-18
physical path-core area within formation. The independent path approaches
must end on its boundary; the partition contains no competing collision
area. PC18 and X71-018 remain held. This is a **plan footprint and owner
partition**, not a mounted shared surface. The next native candidate must
copy the same grade vertices at both approach joins, verify the compressed
feather's terrain tie-in, and retain the exact old s31 support/cap. No
metres, route opening or device evidence result from this screen.

Replay from repo root:

```sh
/usr/bin/python3 tools/breakwater_qa/e05_pc18_ownership_screen.py |
  cmp - docs/breakwater-docks/qa/e05-pc18-ownership-screen.json
```
