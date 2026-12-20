# N04 s81 east rim: native breakpoint grade rejection

This disposable trial splits the terminal east rim by projected edges of the
actual pre-cut collision triangles and pins the split points to live downward
rays. The prior walk coupon mounts and original gate/stop check passes before
the new shape is considered. The original 72 paired seam locations, 0.35 mm
seam limit and 5.3% grade limit are unchanged.

Godot 4.8 (6b1d9928d) found seven east-rim breakpoints; the last three
hit the native Arm3 feather. Peak candidate grade increased to **6.71027%**
and the gate rejected installation before clipping any source collider. The
last two measured feather points alone rise 0.297 mm over about 4.84 mm in
plan (~6.14%), so simply fanning to a different interior point cannot make
that straight edge segment satisfy 5.3%. Do not claim a seam pass or road
credit. An alternative needs a footprint that avoids this steep strip, or
an independently measured and guarded feather regrade; neither is verified.

Apply the adjacent east rim reproducer patch **only** to an isolated clean
checkout (tested base a4688cdddfb25dddd706b49eb8426241745b7230). This is the
entire experiment patch, not a delta to apply over the old mixed patch.
Run with the original warmed/imported project assets:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/n04_va_y04_s81_mixed_gate.gd
```

The command must reject with exit 1 for this specimen. The native report is
stored beside this note. No installation, opening, game setting, or metres
changed.
