# J08 exact-prefix splice trial

The proposed one-owner build holds the exact old station sequence through
s394.25, independently emits the original span as a control, and rejects
any difference in the retained road face vertices, authoring coordinates,
or macro cut quad vertices. Only the downstream join is resampled. The
test compares full native ray signatures with only identity of the two
test scene roots removed. It retains the original cap and physically
tests both ends of the closed new strip.

The patch is opt-in diagnostic source. It is neither an approval nor a
road addition. No through fixture is installed or opened.

Apply in a disposable checkout of `42f04ec2213b62f9a471579699214c034c32f762`:

```sh
git apply docs/breakwater-docks/qa/j08-exact-splice-reproducer.patch
timeout 600 godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/j08_one_owner_mounted.gd
```

## First full-host outcome: rejected

Native generation admitted the candidate with **728 original triangles**
and **26 original cut quads** confirmed exact. All 90 original caps were
byte-identical and the two closed-end panels passed 84 obstruction rays.
All 304 candidate rays hit a surface within 0.004054 mm of the expected
height. The first run's path assertion omitted the carriageway suffix,
so those 304 rays did not pass its ownership check; the reproducer fixes
the assertion without changing geometry or tolerances.

The independent exact protected comparator still rejected **14 of 98**
witnesses (down from 34), all with unchanged collider path and no missing
floor. Maximum Y difference: 0.001908 mm. Maximum normal-vector delta:
0.000003870. One old carriageway centre sample at s393/u0 has the same
height but slightly different normal, consistent with an ambiguous
triangle-edge ray even though the emitted old faces match. The other
13 are existing macro areas outside the hard road; inspect downstream
macro triangle clipping and partition exact uncut faces before
remounting. Do not relax these assertions or count the candidate.

The [native rejection](j08-exact-splice-native-rejection.json) records all
14 paired witnesses and the emitted footprint. The [OGR replay report](j08-exact-splice-footprint.json)
is an independent plan check only.
