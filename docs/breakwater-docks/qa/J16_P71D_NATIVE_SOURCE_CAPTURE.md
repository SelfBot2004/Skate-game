# J16: original footway, verge and cap captured in Godot

Read-only native capture from the exact opt-in EastP71RoadApproachQA
host at fixed 60 Hz, before any replacement. The script verifies mesh
and collider vertex order plus UV2 station/offset alignment. Both
captures produced byte-identical geometry and barrier evidence.

The real old fade contains ten positive footway faces, ten verge faces
and retained toe faces. The walk/verge and walk/toe each share six
literal seam points. The old footway and verge also share the actual
end pins at s15.50 with their downstream counterparts. All 72 existing
floor rays and all ten two-way cap rays hit. The protected cap remains
at s15.66 and the measured native terminal clearance is 69.954 mm.

The separate GDAL proposal uses the literal old fade corners plus a
curved macro prefix pinned to the old s14.25 outline. It yields a
12.598063 m² footway and 4.549160 m² nontravel verge, with zero
projected old/new overlap and zero overlap with the original barrier.
The combined projected footprint stays 70.045 mm away from the live
cap. The cap still overlaps 0.323953 m² of the old pavement beyond the
endpoint and must not be removed.

This differs from the earlier source-profile emulation. Any future
replacement must cut the shared prefix from the true macro owner once
and replace only the twenty identified old fade faces. The native toe
and height weld still need a joint proof. **No candidate was mounted
or opened, and no pavement metres were credited.**

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 \
 -s tests/j16_p71d_native_source_capture.gd >/tmp/j16-source.log
/usr/bin/python3 -B tools/breakwater_qa/j16_p71d_captured_partition.py /tmp/j16-source.log
# Optional --cuts emits exact face ordinals and projected prefix WKT, not a patch.
```
