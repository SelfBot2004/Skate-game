# Breakwater Docks R7.4: second custom asset pass

This isolated Godot preview extends the first custom asset pass. It adds work details in specific reserved pockets, not in the skating lanes or across held routes. Existing terrain, roads, original collision shapes, and the default game scene are unchanged.

| Area | Placement |
|---|---|
| Y08 weighbridge service strip | 13 calibration-service props in eight groups, clear of the deck, access and physical holds. |
| WST17 rail enclosure | Three original sorting carts and three slatted screens in the service enclosure, clear of held Y42. |
| Y44 marine repair terrace | An original impeller service tray and grease tin on the existing workbench. |
| B11 pump house | Three assemblies on the east gable: feeder enclosure, covered tray and terminal heads. |
| B24 workshop | Four wall-mounted assemblies: an aircon unit, two unlit floodlights and security fittings. |
| B14 welfare frontage | A bench, bin and freight-office identifier board beside, not on, the closed welfare footway. |

## Open in Godot

- District: `res://examples/breakwater_r74/BreakwaterR74CustomAssetPass2QA.tscn`.
- B14 welfare frontage: `res://examples/breakwater_r74/w6_b14_frontage/B14FrontageQA.tscn`.

Nothing in this pass opens a road or a crossing. These are source previews, not an Android release or a device benchmark.

## Combined regression

Import first with pinned Godot 4.8.stable.official.6b1d9928d. Compare the fresh district assembly to the last verified custom asset pass at a fixed 60 FPS:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_premade_asset_pass.gd -- \
  res://examples/breakwater_r74/BreakwaterR74CustomAssetPass2QA.tscn \
  --against=res://examples/breakwater_r74/BreakwaterR74CustomAssetPassQA.tscn \
  --visual-mount=MoreFreight --visual-mount=MoreRail --visual-mount=MoreQuay \
  --visual-mount=MoreUtilities --visual-mount=MoreWorkshop --fresh
```

The [native district comparison](custom-asset-pass-2-native.json) passed all
13,200 checks. All 916 existing collision shapes and 12,272 road/access
probes matched with zero height drift. The five combined mounts added no
colliders. To avoid doing the expensive baseline twice, this run loaded it
first and waited after capturing its samples, then mounted the complete
candidate fresh. No assertions or tolerances changed.

## Focused checks

- Y08: 134 native checks for 13 props in eight groups, with four physical
  holds and the original deck intact. Maximum support gap was 0.244 mm.
- WST17: 169 checks and 50 unchanged native rays for six objects; OGR found
  at least 5.095 m clearance to held Y42.
- Y44: 31 checks on the actual bench, including eight support rays and a
  minimum 0.067 m gap to the existing tool chest.
- B11: 30 checks with the original architecture, nine wall supports and
  25 unchanged south-entrance rays with the door still closed.
- B14: 2,493 checks in the actual W6-B14 fixture. All three frontage props
  mounted; the 80 original cap footprints, 1,056 deck and kerb rays,
  264 edge-ground rays and 16 kerb side contacts were retained. No new
  pavement or opening across held PC49.
  The [exact layout screen](w6-b14-frontage-native.json) puts the nearest
  new prop 1.635 m from the original pavement and 4.623 m from the
  PC49 reservation. The seven static shapes are local to this preview.
- B24: 284 checks; all 136 before/after ground and closed-door rays matched.
  Four assemblies fit the original wall with zero measured mount error and
  at least 3.325 m of headroom. No lights or collider changes.
