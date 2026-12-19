# T07 and RT25 closed practice assets

A separate Godot QA attachment, not a playable-map or traffic change:

| R7.4 reservation | Premade visual and fit | Independently authored riding surface |
|---|---|---|
| T07 Low courtyard quarter | [Tevy Skate Quarter Pipe v1](https://tevy.dev/models/skate-quarter-pipe), Pack 19 compatible LOD1, 226,348 bytes, CC0-1.0. Ground scale (0.73, 0.687, 0.625) fits the 3.0 × 2.5 m reserve. | Near-circular resampled transition, short top deck and side barricade faces. No route to the top deck is added. |
| RT25 South plaza manual | [Tevy Skate Funbox v1](https://tevy.dev/models/skate-funbox), Pack 19 compatible LOD1, 220,456 bytes, CC0-1.0. Ground scale (0.445, 0.557, 0.374), rotated 45° to stay in the 1.8 × 3.0 m reserve. | Two eased banks and a flat manual platform; the decorative trim is not a grind surface. |

Files in `art/bd04/skate_assets/{courtyard-quarter,south-plaza-funbox}`
retain the accompanying upstream ASSET_SOURCE metadata, including pinned
original checksums. Published compatible byte hashes:
- T07: `aaf110770368054ef5c5f8b857a51128b2bec6090b19e2086bf56d3d0c415ef2`
- RT25: `5512d186d2a95a7b62e65dafa891cfc463747112bd0aafe1a51d7102feb8e53c`

Each loads at the corresponding plan reservation after checking its exact
transformed corners and native macro-floor support with 25 samples plus
87 approach probes. The pre-flight route reservations stay clear (7.0 m from T07's
protected placement/approach band to its nearest skate route K3-02; 1.386 m
from the complete RT25 reserved envelope to W3-10). The ground remains the
owner of its approaches. No
derived render collision, new ground owner, physics tuning, or approval
of the connecting approach links. These are small destination pieces,
not replacements for the planned mega-pipes or bowl cuts.

Attach `T07RT25PracticeDressing.tscn` under any identity parent with the
complete generated macro terrain higher in its scene tree. It withholds
individual props if the exact plan witness or surveyed ground fail.
Open `BreakwaterR74T07RT25PracticeQA.tscn` for the geometry cameras or
run the following after a normal editor import:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_r74_courtyard_practice_gate.gd
```

## Native test boundary

The checked-in [native report](../../../docs/breakwater-docks/qa/T07-RT25-practice-native.json)
has 207 geometry, contact and approach checks. Against original terrain,
the fitted T07 toe error is 1.249 mm and RT25 is 10.790 mm; T07 geometry is
tested, not approved as a rider entrance. On RT25, 12 stock coasts (two
directions, two speeds, three offsets) all traversed; 10 recorded grounded
ticks on the deck. Two 4.8 m/s passes at the same off-centre offset flew
over the deck through the bank crest. This is a closed trial, not a
strict grounded traversal guarantee or changed rider handling.

The Pack 19 stair set was considered for H06 but is not mounted here:
the prefab's elevated upper landing needs a separate designed approach
and bypass. No replacement of the planned hero or stair geometry.
