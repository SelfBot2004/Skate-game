# Ship Out closed miter diagnostic

**Full inherited host verified:** Godot 4.8.6b1d9928d on a4688cdd with the exact candidate completed **416** checks, including all **80 inherited road closures**, **112 bilateral ray hits on the four existing path panels**, and **24 seam rays**. Maximum sampled surface error was 0.004798 mm. The [opt-in closed QA scene](../../../examples/breakwater_r74/shipout_miter/README.md) is now checked in. All four footway panels remain physically in place. The miter contributes no new measured footway or road credit and no release, skating or Android approval.

[Full host evidence](shipout-miter-full-host.json). In an imported checkout, reproduce with:

```sh
timeout 420 godot --headless --path . --fixed-fps 60 --disable-render-loop -s tests/shipout_miter_gate.gd -- --full-host
```

## Earlier isolated diagnostic (historical)

Baseline: `007604532a9454b6aa4fb8e1c9564ffb5f8a5b15`. The candidate is distributed only as a patch; no active map, fixture, route, or credit changes. The surveyed 4.02051 m infill is trapped by all four original closure panels, including both interior panels. Do not count or open it. Static geometry clears K3-24/K3-25/K3-26 by at least 6.812 m and has zero positive-area overlap with either approach. The plan witness also screens an independent, unbuilt K3-24 alternative (s26.50–38.25, 11.75 m).

Pinned Godot 4.8.stable.official.6b1d9928d, fixed 60: the authoritative macro plus exact W306/W307 fixture passed **415 checks**, with 204 new deck and kerb rays, 24 bilateral seam rays, 68 untouched outside macro rays, 112 bilateral hits on the four original closure panels, and 0.0048 mm maximum floor error. The full inherited host timed out (**exit 124**, 165 s), without an assertion marker. Its inherited 80 road closures are not verified for the combined candidate. Headless evidence does not certify skating, accessibility, or mobile performance.

## Reproduction

Verify the plan witness from the diagnostics checkout:

```sh
/usr/bin/python3 tools/breakwater_qa/shipout_miter_screen.py --verify
```

In an imported disposable checkout of the exact baseline, apply the adjacent patch (the check was run against that exact baseline). Keep the candidate and panels unchanged during the longer full-host retry:

```sh
git apply --check /absolute/path/to/shipout-miter-reproducer.patch
git apply /absolute/path/to/shipout-miter-reproducer.patch
godot --headless --path . --fixed-fps 60 --disable-render-loop -s tests/shipout_miter_gate.gd
timeout 420 godot --headless --path . --fixed-fps 60 --disable-render-loop -s tests/shipout_miter_gate.gd -- --full-host
```

Evidence: [plan witness](shipout-miter-screen.json), [narrow native witness](shipout-miter-native.json), [candidate patch](shipout-miter-reproducer.patch).
