# Ahead-of-rider synthetic terrain continuity

On exact head e315b94783a14d04ccb8212a6d315a1f8245b727, official Godot 4.8.stable.official.6b1d9928d, fixed 60, the read-only observer samples three lateral strips (−0.18, 0, +0.18 m relative to travel) at the starting location and one, two and three horizontal requested-motion tick lengths ahead. Each ray excludes the rider RID. Within each strip later hits must be owned by the same collider as the starting hit. The measured quantity is the actual surface height change less the change expected from the previous floor plane, in mm. This is a terrain witness, not a capsule collision test, not a check of clearance against an absolute threshold, and not a change to game physics.

The reducer validates that the complete native synthetic stock-release and controlled ridge records match their previously published hashes. Two genuine no-input convex departures, 48 known false losses on stock crown, and 132 positive-world-Y stock healthy neighbours within three ticks of a flag:

| Cohort | 1 tick ahead | 2 ticks ahead | 3 ticks ahead |
|---|---:|---:|---:|
| Convex release | ~0 mm | −50.77 to −50.73 mm | −117.34 to −117.29 mm |
| Crown loss | −0.00053 to −0.00002 mm | −0.00093 to −0.00020 mm | −0.00122 to −0.00043 mm |
| Uphill grounded neighbours | −0.00060 to +0.00014 mm | −0.00092 to −0.00012 mm | −0.00119 to −0.00027 mm |

Values are the range across frames of the most negative strip at each horizon. The genuine releases are nearly coplanar within the next requested step, but not at two or three step lengths. The false loss and healthy ranges overlap. This large synthetic crest does not represent gradual true crests or a validated cutoff. The sample uses straight tangent extrapolation and the two crest arms travel faster than the low-speed loss arms; neither actual E03/E06 nor high-speed weak-crest discrimination was tested. This supports gathering a wider continuity witness in mounted fixtures, not applying extra force or classifying any frame as grounded.

## Reproduce

Use an imported disposable exact-baseline checkout and apply only [the observer patch](e03-continuity-probe.patch).

```sh
mkdir -p logs
export E03_CONTINUITY=1 E03_BLEND_RELEASE=1 E03_SPLIT_GRADE_CROWN=ridge E03_RIDGE_WITNESS=0
godot --headless --disable-render-loop --fixed-fps 60 --path . -s res://tests/diagnostics/e03_stock_release_controls.gd > logs/release.log
godot --headless --disable-render-loop --fixed-fps 60 --path . -s res://tests/diagnostics/e03_synthetic_support_ab.gd > logs/ridge.log
python3 docs/breakwater-docks/qa/reduce_e03_continuity.py logs
```

Compare the output to [the saved evidence](e03-continuity-probe.json). No source, closures or gameplay settings are changed by this evidence.
