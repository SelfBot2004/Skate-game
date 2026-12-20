# Synthetic convex-crest continuity control

Official Godot 4.8 stable (full engine revision checked), 60 fixed physics ticks,
unchanged stock Rider, single-owner triangulated synthetic floor, and no pop
input on any crest. The six original flat/crowned pop and sharp convex arms
are retained. Four rounded cross-sections (radii 3, 6, 12, 24 m, sloped tangent
continuation) use four initial speeds in both directions. Genuine release
requires at least six consecutive air ticks, at least 80 mm of excess vertical
gap in that same airborne run, and subsequent landing. Short floor-flag runs
are not labeled real releases.

Native three-strip offsets use the final requested displacement before native
movement. The standalone observer uses the preceding externally observable
horizontal velocity over the fixed timestep, not the exact native request. It
uses the same ±0.18 m lateral spacing, fixed 0.05/0.10/0.20/0.30 m horizons and
signed previous-plane residual convention. Per-strip synthetic samples are
compared descriptively with the min/max of all individually owned strips at
each horizon in the 105 native, non-cap N03 first losses; an interval overlap
does not justify contact classification or a gameplay change. Mounted E06
public data separately reports tangent movement, downward capsule supports and
guard contact, but has no matched forward-strip series to compare.

The slow rounded arms at 4.15 m/s do not establish genuine release. For
qualified faster rounded crests, short horizons can still lie wholly within
the N03 false-loss range despite passage into a genuine airborne arc. The
longer time horizons happen to separate these particular fast synthetic
examples from N03. That is not a passing cutoff: the actual speeds differ and
gentler genuinely released crests at mounted-road speeds remain unobserved.
Flat and graded commanded pops have real stock landings with continuity still
present; their profile readings describe the floor, not jump intent.

Run in the imported pinned checkout, no settings or source changes:

```sh
q=docs/breakwater-docks/qa
for enabled in 0 1; do
  N03_CREST_STRIPS=$enabled godot --headless --disable-render-loop --fixed-fps 60 --path . \
    -s "$q/n03_crest_continuity.gd" > "/tmp/n03-crest-$enabled.log" 2>&1 || exit 1
done
python3 "$q/reduce_n03_crest_continuity.py" /tmp/n03-crest-1.log /tmp/n03-crest-0.log \
  "$q/n03-arm5-native-continuity.json" "$q/e06-native-request.json" /tmp/n03-crest.json
```

The reducer requires bit-identical outcomes and onset state with ray
instrumentation on/off (excluding the strip measurements), verifies the
pinned engine, and emits trial-level evidence. Raw marker logs stay outside
the repository. No production rider, thresholds, surfaces, closures or road
ledger change.
