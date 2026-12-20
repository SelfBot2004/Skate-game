# Normal gravity contact experiment (rejected)

Disposable exact source f9239a491c8d6c6ee834f0c526c1433c5ec0d471, native Godot Physics 4.8.stable.official.6b1d9928d, fixed 60. The optional candidate adds only the normal component of physical gravity to the collision solver request when already grounded and not popping. Its existing tangent momentum variable and direction are not changed. There are no added snaps, flags, tolerances, geometry changes or contact thresholds. Separate matched diagnostic arms temporarily disable the engine built-in snap in both stocks and candidates.

Do not integrate. The candidate with default engine settings passes all 12 existing categorical launch/landing checks, but shifts both uncommanded convex crest releases about 0.154 m farther along travel, shortening both releases from 48 to 47 air ticks. All 10 intentional ollies remain 59 air ticks and land. The crest differs despite no change to explicit jump input. The candidate fails the stronger unchanged-natural-release requirement and never advanced to mounted E06/E03, terminal checks, or a full energy/speed regression. No change to production.

## Reproduce

Apply [the experiment patch](e06-normal-load-reproducer.patch) only in a disposable imported checkout. Do not merge this Rider patch. Run both existing diagnostics for each candidate/control pair:

```bash
for load in 0 1; do
  for no_snap in 0 1; do
    for script in e03_synthetic_support_ab e03_stock_release_controls; do
      E06_NORMAL_LOAD=$load E06_NO_SNAP_CONTROL=$no_snap E03_SPLIT_GRADE_CROWN=ridge E03_BLEND_RELEASE=1 \
        godot --headless --disable-render-loop --fixed-fps 60 --path . -s "res://tests/diagnostics/$script.gd"
    done
  done
done
```

## Measured synthetic contact counts

| Engine snap for both | Stock crown losses | Candidate crown losses |
|---|---:|---:|
| Default | 48 / 1,575 | 0 / 1,575 |
| Disabled only in the isolated comparison | 48 / 1,575 | 0 / 1,575 |

Both mirrored uniform-crossfall controls had zero losses in all four arms. All four report zero wrong owners and zero side flags. Thus the synthetic crown benefit did not depend on the built-in snap, but the crest timing regression did not either. Actual force/impulse magnitudes were not measured. Full results and record hashes are in [the evidence JSON](e06-normal-load-control.json). In both snap modes the stock release record is byte-identical to the prior historical hash, and the candidate release record matches across the snap settings.
