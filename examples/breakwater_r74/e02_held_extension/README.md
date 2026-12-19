# R7.4 E02 capped extension

Optional QA scene only. Extends the previously staged s52–145 E02 WST15
bypass to s146.75 (+1.75 m). Retains the surveyed upper axis, full 7.3 m
crowned carriageway, two 1.8 m footways, kerbs and standard 1.25 m feather.
The north end panel moves from s144.84 to s146.59; the south panel and
the former WST15 access are unchanged. E05 and J18 are held; no through
route, navigation, default scene, rider release or build changes.

Run from the repository root. Use a writable Godot data directory:

```sh
E02_EXTENSION_FOOTPRINT=/tmp/e02-extension-footprint.json godot --headless \
  --path . --script tests/e02_held_extension_gate.gd
/usr/bin/python3 tools/breakwater_qa/e02_held_extension_footprints.py \
  /tmp/e02-extension-footprint.json
```

The OGR gate tests the actual emitted mesh and both closure panels, with
at least 0.40 m protection for all mapped standalone reservations.
