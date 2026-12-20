# N04 strict combined compact replay

The native hard-pin lower and upper corners joined to the new strict
middle pass 2,368 reduced Godot checks. There are 2,304 triangles
(400 lower, 896 middle, 1,008 upper). Each transverse edge in the packed
mesh still has one incident triangle per side. All 54 seam rays (exact
and ±2 mm) hit the one assembled draft collision body. All four outside
controls still hit the expected original support and miss the draft.
The named old void remains empty in captured source and now hits
strict middle triangle 252, to 0.000020 mm vs the exact binary32 prediction.

Independent Fraction clipping of all 2,304 packed projections against the
union of captured protected source lists evaluated 42 hard candidate
pairs (26 source faces) and 3 cap candidate pairs (16 source faces); both
positive intersection areas are **exactly zero**. No float32 rounding
overlap is accepted by tolerance. This is stronger than the previous
sampled middle compact test.

These are independent old/draft masks, not an installed terrain cut. The
original lower macro T-junction gap is unresolved; no full host mount or
route opening. A source-aware cut must preserve every original gate, cap,
exterior witness and reservation, with actual ownership over the bounded
macro seam before release.

```sh
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_strict_full_exact.py |
  cmp - docs/breakwater-docks/qa/n04-va-y04-s81-strict-full-exact.json
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/n04_s81_strict_combined_compact.gd
```
