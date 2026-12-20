# Breakwater Docks R7.4: custom asset placement pass

This pass reuses approved project models and adds original low-profile service detail. It is an opt-in preview on top of Premade Pass 4, not a replacement for existing terrain, freight stock or roads.

| Area | Placement |
|---|---|
| Y02 freight apron | Lashing racks, twistlock bins, pallets and a reefer rack held outside the swept vehicle and staff strips. Y01 was held. |
| Y41 rail apron | Two lashing racks, two lock bins and two handling carts. The rail-front operating strip and Y42 remain clear. |
| B27 process plant | Two static stock pads with four staged pipe spools on support cradles, outside the staff lane. |
| B11/B12 quay buildings | Four shallow cover and conduit assemblies fitted to existing north-wall lamp locations. No new lights or collision shapes. |
| Y04 workshop | Seven supported storage and workshop props behind the existing locked gate, in a separate hosted preview. |
| N05 campus | Two benches, an unlit pole and a bin, in the existing campus preview rather than a second terrain in the district scene. |

## Opening the previews

- District: `res://examples/breakwater_r74/BreakwaterR74CustomAssetPassQA.tscn`.
- Y04 workshop: `res://examples/breakwater_r74/y04_service_stock/WorkshopsQA.tscn`.
- N05 campus: `res://examples/breakwater_r74/BreakwaterR74N05PublicRealmQA.tscn`.

The existing main game scene, road coordinates, barriers and route-opening status are unchanged. No APK or target-device performance claim. Existing asset IDs and provenance are retained; adding placements is not a claim that new asset types or routes are complete.

## Native regression

Import the project first. The district comparison uses the exact new preview entry point and Godot 4.8.stable.official.6b1d9928d at a fixed 60 FPS.

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/breakwater_premade_asset_pass.gd -- \
  res://examples/breakwater_r74/BreakwaterR74CustomAssetPassQA.tscn \
  --against=res://examples/breakwater_r74/BreakwaterR74PremadePass4QA.tscn \
  --visual-mount=CustomFreight --visual-mount=CustomRail \
  --mount=CustomUtilities --visual-mount=CustomQuay --fresh
```

The [combined district gate](custom-asset-pass-native.json) passed all 13,180
checks in the fresh preview. All 898 inherited collision shapes and 12,272
road and reserved-access probes matched with zero height drift. The B27
stock adds 18 collision shapes away from protected routes; the other
three district mounts are visual-only.

## Targeted evidence

- Y02 freight: 171 native checks, 10 groups and 16 models; maximum ground
  support error 0.244 mm. The test used the real macro formation and original
  western freight scene, not the entire district.
- B27 utilities: two footings, 18 real ground supports, four pipe meshes and
  3,672 matching terrain columns in a fixture with the actual macro formation
  and earlier plant. This isolated test did not mount the production caps.
- B11/B12 quay: 104 checks on the original architecture and utility-facade
  scenes, four existing lamp associations and 16 wall attachments. The
  lightweight fixture does not establish full-map pavement support.
- Y04 workshop: 843 native checks, seven props with seven bounded collision
  proxies, 234 unchanged protected corridor probes and the locked gate.
- Y41 rail: 109 checks with the authoritative macro formation and original
  Y41 placement groups, including six props, 51 unchanged physics rays and no
  added colliders. The isolated fixture did not mount the rest of the district.
- N05 campus: 875 native checks with four mounted textured props, both
  original physical caps, 652 unchanged inherited shapes and 205 unchanged
  road and footway probes.
