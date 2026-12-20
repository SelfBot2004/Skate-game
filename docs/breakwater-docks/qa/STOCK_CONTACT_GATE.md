# Reproduce stock contact and release gates

Use an imported disposable checkout containing the pinned baseline
`e315b94783a14d04ccb8212a6d315a1f8245b727` and these two runner files. The
runner refuses changed baseline inputs, project overrides and registered
native extensions. Use official Godot `4.8.stable.official.6b1d9928d` and
let its editor import finish before testing. If current source differs
from the baseline, start in a separate clone checked out at that exact
commit, then copy only this runner to the same path in that clone. Fetch
the baseline commit first if it is not present in a shallow clone.

```sh
godot --headless --editor --path . --import
python3 tools/breakwater_qa/run_stock_contact_gate.py all
```

Run a subset by replacing `all` with `synthetic-release`, `e06-contact`
or `e06-release`. All modes pin 60 Hz, remove ambient E03/E06 and Godot
environment overrides, use isolated XDG dirs and require exactly one
error-free result with the recorded hash. `--timeout` sets the per-test
limit; `--godot` selects the executable. The E06 release check generates
a temporary stock-only copy of the existing diagnostic, not a project edit.

A successful runner exit means **the baseline was reproduced**, not that
the road passes: the E06 contact engine exit must be 1 because only 24/48
strict trials pass. Its known 230 floor-contact flags and physical guard
outcomes remain in the exact hashed record. Neither road openings,
Android runtime nor gameplay changes are tested here.
