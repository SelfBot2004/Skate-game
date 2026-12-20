# E03 stock contact: XZ translation changes the reproduced misses

The same 576 local triangles, unchanged stock rider, headings, target
velocities and lateral offsets ran in pinned Godot 4.8.stable.official.6b1d9928d
at 60 Hz. Only the StaticBody's XZ transform and the probes/rider spawn
were translated together; the profile and lengths were not re-evaluated
in translated coordinates. Twelve trials and 45 calibration rays ran for
each profile in each of the three arms.

| Profile | (0, 0) | (-110, 90) m | (110, -90) m |
| --- | ---: | ---: | ---: |
| Flat | 0 / 1,614 | 0 / 1,614 | 0 / 1,614 |
| Crown only | 0 / 1,614 | 0 / 1,614 | 0 / 1,614 |
| Grade only | 0 / 1,575 | 0 / 1,575 | 0 / 1,575 |
| Grade + crown | 48 / 1,575 | 39 / 1,575 | 32 / 1,575 |

Only the uphill exact-centre trials at 2.17 and 4.15 m/s flag a contact
loss, always for one tick following a floor tick, with the expected
floor owner under the rider. There were no ownership misses or wall
ticks in any arm. Sample counts were identical, but many flag ticks
shifted. This rules out a response determined by local mesh geometry
alone in this fixture. It is consistent with world-coordinate precision
in the contact/motion path but does not identify the operation or predict
any particular dockyard seam. No controller, flags, thresholds or
production coordinates changed.

```sh
for k in unchanged negative_x positive_x; do
  E03_AB_TRANSLATION="$k" E03_SPLIT_GRADE_CROWN=1 godot --headless --path . \
    --disable-render-loop --fixed-fps 60 -s tests/diagnostics/e03_synthetic_support_ab.gd \
    > "/tmp/e03-$k.log" || exit
done
/usr/bin/python3 tools/breakwater_qa/e03_world_translation_ab.py \
  /tmp/e03-unchanged.log /tmp/e03-negative_x.log /tmp/e03-positive_x.log
```

Exact tick lists and control counts: [e03-world-translation-ab.json](e03-world-translation-ab.json).

## Same world geometry, different coordinate encoding

At (-110, 90) m the same representable XZ translation can instead be
baked into the collision vertices with the StaticBody at the origin.
This second A/B keeps the world vertices and rider spawn unchanged.
The grade-and-crown case again reports 39 flags in 1,575 samples, but
only six flag ticks coincide with the transform arm (four at 2.17 m/s,
two at 4.15 m/s). Separate flat, grade and crown profiles still have
zero flags and all floor-owner/side controls pass. Equal counts would
have missed the changed contact sequence. The representation alone
can change which tick trips the stock contact classifier in this
fixture; neither variant fixes it or changes the production scene. The baked arm repeated with the same tick signatures.

Run the same 60 Hz command with `E03_AB_TRANSLATION=negative_x` and
`E03_AB_BAKE_TRANSLATION=1`, then pass the output to the existing summary
command with `--baked /tmp/e03-baked.log`. See
[e03-world-encoding-ab.json](e03-world-encoding-ab.json).
