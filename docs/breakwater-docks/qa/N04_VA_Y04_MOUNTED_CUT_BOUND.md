# N04 and VA-Y04: actual held district cut bound

The previous portal specimen is not safe to install as a world overlay.
This read-only fixed-60 Godot run mounted the exact, unmodified
`BreakwaterR74N04Y05JoinTrialQA.tscn`, including its original road hold
panels, Y04 apron, six-metre driveway and actual locked gates. The check
passed 245 native geometry/closure assertions and two export checks, with
220 perimeter samples, all ten actual gate rays and all 12 outside stop
rays. Not one fallback/sample pad or synthetic closure stood in for these.
The result is a bounded work plan, not a new runtime floor or route release.

- The two-ramp footprint shares **19.350644 m²** with the macro formation,
  **10.996930 m²** with the western footway and feather and **0.177188 m²**
  with an existing end skirt.
- The T-grade shares **72.980353 m²** with the actual macro and
  **17.466608 m²** with the two existing `TieInCaps` skirts. These are
  *ground surfaces*, not the six physical stop panels; the two are
  separate and the panels must remain exactly as mounted.
- OGR balanced original area against retained area and candidate overlap,
  owner by owner within 0.0000001 m². Combined trimming is bounded to
  **92.330997 m²** macro, **10.996930 m²** west footway/feather, and
  **17.643796 m²** end skirts. No candidate interior intersects old
  carriageway, kerb or apron. Snap the tiny (<0.00003 m²) numerical
  boundary against the VA owner in the next prototype, rather than cutting
  or replacing VA asphalt.
- A blind 120 mm bevel ring is not an accepted trim: it intrudes on
  **0.154367 m²** of retained kerb and **0.477210 m²** of preserved VA.
  Original terrain only 5 mm outside the ramp is up to **27.043 mm lower**;
  old footway at that offset is up to **43.635 mm higher**. Those jumps
  were not present in the isolated end-to-end portal samples; do not
  substitute a flat apron or cut only under the hard ramp.

## Next mounted prototype

1. Subtract ramp and T-grade exactly once from exposed macro and the two
   native groups of end skirts, keeping their original stop panels.
2. Restrict transition geometry to per-owner sides actually needing a
   grade tie. Clip it short of original kerbs, the exact driveway boundary,
   and approved protected envelopes before grading it.
3. Keep the old road/kerb/yard/driveway owners and endpoints unchanged. In
   the full held candidate, rerun native coverage/height at the feather
   seam and actual gate and outside stop baselines. No access or mileage
   until the separate integration/ride gates clear.

## Reproduce from an imported checkout

```sh
N04_VA_MOUNTED_EXPORT=/tmp/n04-va-mounted.json \
  godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/n04_va_y04_mounted_cut_witness.gd
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_mounted_cut_bound.py \
  /tmp/n04-va-mounted.json --verify
```

The large geometry export stays disposable. The compact
[native cut bound](n04-va-y04-mounted-cut-bound.json) records both signs of
outboard height differences, overlap areas and actual source counts. Road,
path and gate-opening ledger credit remain zero.
