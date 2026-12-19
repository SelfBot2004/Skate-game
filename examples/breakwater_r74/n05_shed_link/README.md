# N05 Welfare East–Shed Approach link (opt-in closed QA)

Fills the measured 2.75 m gap at s166.25–169 with full-width 5.5 m carriageway to make a 16.25 m continuous but externally capped section (s160.75–177). Only the two obsolete internal barriers are retired. The gradual easing merges the compact welfare apron and surveyed shed centreline without changing either outside barrier or encroaching on J11 / B04.

From repository root with imported assets and Python GDAL bindings, run:

```sh
godot --headless --disable-render-loop --script tests/n05_shed_cut_export.gd >/tmp/n05-cuts.log
/usr/bin/python3 tools/breakwater_qa/n05_shed_link_plan.py /tmp/n05-cuts.log
godot --headless --disable-render-loop --script tests/n05_shed_link_native.gd
```

The paired verifier checks the loaded terrain, carriageway, kerbs and caps against their actual original counterparts. This is source-only evidence; no stock-rider, Android, visual or route-opening approval is implied.
The plan audit records the first run's 72/75 target-formation false positives (none in either B04 reserve). The replacement grid is inside the actual reserved polygons, alongside the unchanged control rows.
