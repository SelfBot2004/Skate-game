# H02 bounded vert trial

Pack 20's **Halfpipe Giant** installed as a closed game-layout trial, not
as the final H02 hero. The R7.4 target is 8 m vert and 24 m ride width;
this authored source gives a 5.8 m crest, 12 m ride width and about
24.93 m overall. No synthetic scale-to-hero claim. Source unchanged,
redistributable original work for Olly's SkateLab project.

The 30 × 16 m operational rectangle is centred x/z **−289, 199** wholly
within the H02 register. The nearest widened crossing reserve (PC11)
is 19.023 m away, the nearest existing prominent skate line (K3-14)
6.750 m, H01 11.000 m, and N03 20.112 m. This no-route preview does
not touch a staged road, hold, or protected T38/T39 envelope. There
is no validated access to its raised decks and no keeper gate change.

The separately authored **2,772-face, single-surface ride GLB** is the
collision owner; the 95-mesh production artwork stays render-only, using
the author's original plywood, steel and coping materials pending the
correct Pack 21 plywood map. The source obstacle/steel-frame collider
is not enabled on the rider layer, and remains in the original kit.
Two separate steel cylinders and authored 11.90 m lines witness coping
geometry in the existing grind detection layer, without wiring them
into default grind search. Installation fails closed if the exact plan,
dry native macro support, loaded mesh bounds/count or pose changes.
The shallow original trough sits just above highest measured support
with native substrate left uncut. No new ground mesh or implied public
entrance.

Place `H02VertTrial.tscn` below an identity-transform ancestor with
the existing `R74Terrain`. Open `BreakwaterR74H02VertTrialQA.tscn`
for the optional observation camera. The standalone assets in
`art/bd04/skate_assets/h02_halfpipe` are verbatim Pack 20 outputs:

- `visual.glb`, 646,984 bytes,
  SHA-256 `1056caab2afb250b7c5b1d6891fdc1c27a7e11c3f6771f29ebda023f71b7b2b6`
- `collision.glb`, 121,104 bytes,
  SHA-256 `f29f37eae93a11e3534619f096a90df2013ca191d334273b8caeaa89e2a8cea0`
- `module.json` contains the matching original metric sample profile and
  coping dimensions. No copied texture binaries.

After regular editor import, run the native surface, coping, and
stock rider regression checks:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_h02_vert_trial_gate.gd
```

## Verified local evidence

The [footprint audit](../../../docs/breakwater-docks/qa/h02-vert-trial-footprint.json)
compares 850 plan reservations with the model and bypass envelope. The
[native proof](../../../docs/breakwater-docks/qa/h02-vert-trial-native.json)
passed all 3,506 assertions including exact media/collision instance counts
and both separate coping lines. Installation verified all 1,275 native
support samples.
Curved-to-flat mismatch was at most 0.10413 mm at sampled profiles/seams;
worst measured directed error anywhere on the curve was 0.36810 mm.
Subgrade variation across the envelope was 49.001 mm.

Stock controller: 12/12 rollups and returns, 6/6 drop-to-opposite-bank
runs, and 2/2 centre-flat ollies landed on the same source ride collider.
No ground ray missed and no rider crossed the swept test bounds. This
does not approve a vert-lip trick, public upper deck access, opening a
gate, full hero geometry, Android build, or visual/performance release.

```sh
/usr/bin/python3 tools/breakwater_qa/h02_vert_footprint.py
```
