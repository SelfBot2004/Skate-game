# W402 east: held stock traversal gate (not yet exercised)

The optional stock harness is a next step, **not an approved route**.
The main V2 held test has no traversal or panel removal. Apply the
separate guarded-stock hook only in an isolated test checkout after the
actual new/old ownership, retained rays and outside barriers all pass.
Do not create an approval file for V2's as-yet unresolved longitudinal
macro-cut difference. Godot parser and two negative controls passed:
missing external proof and a failed held gate both start zero trials.

The optional hook additionally requires the same independently accepted
mouth payload, temporary guard plan and protected witness buffer to match
exact content digests, and same actual six box footprint records, original
cap records and native macro cut polygons in the new mount. No data in a
third-party scene can authorize removal. The hook is inactive by default.

An approved, isolated run can disable only its own temporary MouthStop
after rechecking five other temporary panels and both original caps in
both directions. It then uses regular throttle/steering with the stock
rider in both directions at a 0.65 m/s target. Start and end are within
the controlled footprint, with no floor snapping, forced running
transforms, or any changes to rider or map defaults. It restores and
sweeps the temporary MouthStop even after a failed traversal; all
original barriers stay live. A failed support, wall, containment, pose,
or final-closure check rejects the trial. Do not use a test result as
permission to open the default scene.

The lock JSON requires schema `w402-v2-full-and-gdal-verified`, the exact
`panels`, `original_caps`, and `actual_outside_macro_cut_quads` from that
successful integrated mount, and `guard_plan_sha256`,
`mouth_mesh_sha256`, and `unchanged_witnesses_sha256` from that same accepted
run. Versioned successors must validate the same data before the hook can
be ported. A blank/mismatched lock is an explicit closed-test rejection.
Keep the raw evidence and note whether the stock test was actually run.

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/w402_east_guarded_stock_lock_negative.gd
```
