# Closed N05 stores-to-shed road link

This opt-in fixture joins the Stores Approach and previously approved Shed link.
It adds 2.75 m of full-width (5.5 m) carriageway at s158–160.75 to form a
continuous, but externally capped, 29 m road from s148 to s177.
The Stores-side apron feathers into the existing compact shed approach at the
tie. Only the internal QA barriers are retired; the two outside barriers
remain. Both B03 and B04 entrances and their pedestrian corridors stay reserved.

With project imports and GDAL Python bindings available, from the repo root:

```sh
godot --headless --disable-render-loop --script tests/n05_stores_cut_export.gd >/tmp/n05-stores-cuts.log
/usr/bin/python3 tools/breakwater_qa/n05_stores_join_plan.py /tmp/n05-stores-cuts.log
godot --headless --disable-render-loop --script tests/n05_stores_join_native.gd
```

No default scene, rider tuning, public route opening or Android/visual approval
is included in this fixture.
