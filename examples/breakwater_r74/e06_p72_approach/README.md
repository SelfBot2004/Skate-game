# E06 workshop approach toward P72

This standalone closed preview extends the existing E06 workshop road from s36.50 to s45.50: **9.00 m new**, for **35.75 m** continuous hard surface (s9.75–45.50). It keeps the 5.50 m carriageway and full 1.80 m opposite-side footway, with a tapered raised maintenance verge on the P72 side. A maximum 0.55 m local sideways adjustment preserves the survey heights, protects the parking and driveway margins and leaves the original west barrier unchanged. The previous inner east stop is replaced by a physical barrier at the new boundary; P72, both planned junctions and driveways are not opened. The original workshop street furniture is still mounted.

This is an opt-in geometry and collision fixture, not a stock-rider, public pavement, device or release claim.

```sh
E06_P72_FOOTPRINT=/tmp/e06-p72-native.json \
  godot --headless --path . -s tests/e06_p72_approach_gate.gd
/usr/bin/python3 tools/breakwater_qa/e06_p72_approach_footprints.py /tmp/e06-p72-native.json
```
