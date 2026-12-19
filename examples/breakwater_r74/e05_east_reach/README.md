# E05 east reach (closed source preview)

One native E05 strip connects the existing s122–155.25 and s158.25–170.50 previews with 3 m of new joining asphalt, and extends the east end by another 7 m to s177.50. Total **10.00 m new**, **55.50 m** continuous in this closed preview. The 7.0 m surveyed carriageway, centre and grade are maintained. The verge is narrowed on the B09 side through the link, and on the E02 side ahead of the new physical stop. Both reserved paths remain closed, including PC50 and the approach to J18. The original west stop near PC50 retains its geometry. Earlier shorter fixture scenes remain untouched; this does not mount a different competing E02 terrain.

```sh
E05_EAST_REACH_FOOTPRINT=/tmp/e05-east-reach-native.json \
  godot --headless --path . -s tests/e05_east_reach_gate.gd
/usr/bin/python3 tools/breakwater_qa/e05_east_reach_footprints.py /tmp/e05-east-reach-native.json
```

The footprint check independently recompiles the existing E02 WST15 road and closure geometry as protected obstacles. No crossing, traffic, default gameplay, stock-rider or phone-build approval.
