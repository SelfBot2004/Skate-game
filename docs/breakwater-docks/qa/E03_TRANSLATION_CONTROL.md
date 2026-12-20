# Synthetic E03 and world-coordinate sensitivity

This is a headless **synthetic** stock-Rider diagnostic, not a change to E03 or a whole-map test. It uses the production branch at `290d27ed3fff433cf30d117663ceccbc78a4d553`, official Godot `4.8.stable.official.6b1d9928d`, stock Godot Physics and 60 fixed physics ticks/frames per second.

The same authored world-relative and local geometry, rider inputs, relative spawn and query geometry are retained in each arm. Only the static body transform and corresponding spawn/preflight positions receive a common XZ translation. Y and the local triangle mesh stay identical. The rider's existing physics, contact margin, sample limits, strict substrate ownership and wall gates are not modified. Different reported results therefore show sensitivity to world coordinates somewhere in this synthetic pipeline, not proof of the engine's private mechanism, a physical defect in the road, a precision fix, or safety of moving the map. The translated coordinate values are test inputs, not controlled at different forced rounding modes. The release suite was tested at its original placement, not under those translations.

To reproduce in a disposable checkout, apply [the diagnostic-only patch](e03-translation-probe.patch) and use the pinned editor/import cache:

```bash
test ! -e override.cfg || exit 2
export E03_SPLIT_GRADE_CROWN=ridge E03_RIDGE_WITNESS=0
for offset in '0 0' '-80 24' '256 256'; do
  read x z <<< "$offset"
  E03_SHIFT_X="$x" E03_SHIFT_Z="$z" godot --headless --disable-render-loop \
    --fixed-fps 60 --path . --script res://tests/diagnostics/e03_synthetic_support_ab.gd
done
E03_BLEND_RELEASE=1 godot --headless --disable-render-loop --fixed-fps 60 \
  --path . --script res://tests/diagnostics/e03_stock_release_controls.gd
```

## Results

| XZ translation (m) | Left uniform crossfall | Right uniform crossfall | Sharp crown |
|---|---:|---:|---:|
| 0, 0 | 0 / 1575 | 0 / 1575 | 48 / 1575 |
| −80, +24 | 7 / 1575 | 1 / 1575 | 37 / 1575 |
| +256, +256 | 8 / 1575 | 10 / 1575 | 24 / 1575 |

Counts are unsupported ticks, not failed tests. All arms had 135 valid preflight rays, no incorrect ownership or rider side contacts, and exit 0. At the origin the only flags were for uphill central crown trials. With the larger translation the uniform profiles gained flags at both centre and +1.505 m offsets; the crown gained one downhill flag. This means a visually identical support layout can produce different tick counts and directions in the synthetic engine/controller path, even when all real substrate witnesses remain owned. No changes to map geometry, stock logic, closures, release approval, or road credit are supported.

Each arm reproduced its result byte-for-byte in two separate processes. Complete record-line SHA-256 hashes include their result markers but exclude the newline:

- Origin, reproduced in separate processes, also matches the prior untouched synthetic stock hash: `11b5549c2eb070bfe244b15f3fd8536babbd66b1582d7177867b07638bcadda8`
- −80, +24: `156851240aef7c822b58c2778e9565e87fef1ae9356662aaf2fb5e876b1931ac`
- +256, +256: `bf09f46a79f8af2aeccccd530b2222cfa5fecaae7585760644bbb9df9e750132`
- Original-placement release controls (all 12, unchanged): `6e5b9f0aef1ee7b9e5d2206d647c405e49c8b86e56c4b86f021a5bf99e4b985b`
