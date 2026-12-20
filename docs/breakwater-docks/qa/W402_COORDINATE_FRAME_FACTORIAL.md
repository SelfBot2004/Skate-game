# W402: exact coordinate-frame sensitivity, not a fix

Source baseline `34d244df66016b1eddd021d6e19d81b55e671b8e`.
Compact Godot 4.8.stable.official.6b1d9928d, fixed 60 Hz, untouched stock
rider. The literal compact mouth/retained-macro fixture contains no
full map or guards. The existing opt-in full-map holds remain untouched.

The two factors independently rebase the static collider's shape-space XZ
vertices or the entire drive world by a dyadic offset (-384, 0, 128)
metres. For each factor combination, every stored position is exactly
recoverable in its original frame with the same binary32 transforms;
20,868 emitted vertices checked, zero discrepancies. Triangle order,
height, published rider and physics options, input policy and
diagnostic stop and floor criteria are unchanged. Target spawn
and stop points use the published calculation before shifting.
The dynamic physics trajectory is not assumed to transform exactly.

| Shape local XZ | World XZ | Uphill 1.1 / 2.2 / 3.3 m/s | Downhill |
|---|---|---:|---:|
| Original | Original | 7 / 9 / 6 | 0 / 0 / 0 |
| Original | Rebased | 7 / 7 / 6 | 0 / 0 / 0 |
| Rebased | Original | 7 / 6 / 6 | 0 / 0 / 0 |
| Rebased | Rebased | 7 / 7 / 6 | 0 / 0 / 0 |

All 24 runs completed at speed on both named floor owners with zero wall
or off-band samples. The compact baseline reproduces the existing
strict uphill gate failure. Some flags move even where their count
matches, and every case keeps its original completion tick at each
direction/speed. Coordinate-dependent numerical sensitivity is supported;
this does not isolate a single engine operation's rounding error, prove
near-origin geometry safer, or remove the persistent uphill mechanism.
Do not pursue origin rebasing as a contact fix based on this test. No
controller intervention, route-opening, road credit or Android result.

## Replay

Use the literal fixture from the steps in [W402_WIDE_PATCH_COMPACT.md](W402_WIDE_PATCH_COMPACT.md),
including the two reproduction patches in a disposable checkout only.
Verify SHA-256 `1a6ebb353d4545ebbbb23979bb1b691d48125eed9ca949c8e05e982bdb8ed472`
for the recomputed fixture. Run after Godot project import in that
separate checkout, and allow sufficient time for process shutdown:

```sh
W402_WIDE_FIXTURE=/tmp/w402-fixture.json \
 W402_FRAME_REPORT=/tmp/w402-frame-diagnostic.json \
 timeout 135s godot --headless --path . --disable-render-loop --fixed-fps 60 \
 -s tests/diagnostics/w402_coordinate_frame_factorial.gd
```

The full per-case flag positions and original source hashes are in
`w402-coordinate-frame-raw.json`. Exit zero certifies input pins,
coordinate-equivalent geometry and the completed diagnostic, not a
strict ride pass. No imported/plugin artifacts or generated fixture
need tracking.
