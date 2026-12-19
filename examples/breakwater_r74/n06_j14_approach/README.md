# N06 west approach to J14 (closed preview)

This opt-in fixture lengthens the existing N06 J14 approach 4.25 m at its west
end, from s81.75 back to s77.50. It retains the full surveyed 7.00 m carriageway
and the existing J14-facing stop. The approach is capped at both ends; J14,
the N06/PC09 crossing, and the K3 links remain outside construction.

The new west end is 1.50 m off the surveyed centerline with a compact raised
kerb and service margin. Across s79.50–88.25 a quintic transition returns to the
existing centerline and cross-section, retaining the existing hard surface east
of the taper. Neither a footway extension nor a rider/Android pass is claimed.

```sh
godot --headless --disable-render-loop --path . --script res://tests/n06_j14_approach_polygons.gd > /tmp/n06-j14-cuts.log
/usr/bin/python3 tools/breakwater_qa/n06_j14_approach_plan.py /tmp/n06-j14-cuts.log
godot --headless --disable-render-loop --fixed-fps 60 --path . --script res://tests/n06_j14_approach_native.gd
```

The plan check reads the exact factory cut cells and physical cap footprints,
not an independent approximation of the centerline; it checks the protected
footprints and current ledger before any native proof.
