# East dock playtest handoff

This is the working plan for one coherent east-side test area, not a new
app, APK, or change to the ordinary SkateLab start scene.

## Verified source base

- Repository: `SelfBot2004/Skate-game`, branch `breakwater-road-handoff`.
- Known-good map/wayfinding base: `6317c1b04415c99d67fe5fd0a5ae4946ab978e75`.
  Fetch the current branch and retain its exact commit and tree when sharing
  any newer tester source. Don't substitute the development branch or an
  older unsigned APK for the map preview.
- Open `res://examples/breakwater_r74/east_wayfinding/EastClosedRoadWayfindingQA.tscn`
  for the verified signed/closed map preview. Its single terrain host is
  `res://examples/breakwater_r74/e02_lower_join/EastClosedRoadLinksQA.tscn`.
  It adds only signage and does not provide or certify the rider entry by itself.

| Preview route | Established native geometry | What stays closed |
| --- | --- | --- |
| E01 Customs → Quay | s96.50–170.25; 73.75 m continuous carriageway inside the preview | Original far barriers, E01 next protected path/crossing |
| E02 Lower | s10.00–31.00; 21.00 m continuous inside the same preview | Original far barriers, J16/J17 and reserved access |
| E03 workshop and E06 P72 | Separate opt-in route previews | Not co-mounted on this terrain; no through E01/E02 route is claimed |

The two east routes are independently selectable, not a through connection
to one another. Keep this distinction when adding navigation instructions.

## Verified pedestrian envelope

The active E01 footway between s98 and s168 passed [6,687 native
checks](east-e01-footway-clearance-native.json): 1,755 sole-floor
columns, 1,053 capsule-clear locations and 20 retained barrier rays.
This is a 70 m verification of already-built footway, not new length
and not evidence of player route completion.

## Recovery and rehearsal aids

- The [east-quay recovery preview](../../../examples/breakwater_r74/east_quay_portal/README.md)
  adds a distinct inward-facing entry at E01 s166.75, 3.34 m before the
  existing far stop. All 116 native checks passed, including a deliberate
  obstructed-spawn rejection and exact co-mounted signs/holds. The short
  stock run made 1.252 m of progress with one raw ground-contact flag.
  This is not acceptance for a full ride.
- The [rehearsal witness sheet](EAST_REHEARSAL_WITNESSES.md) checks five
  world-space anchors and the two separate route-end caps. It's source
  evidence, not an actual camera, player control, or rendered screenshot.

The E02 west-side footway passed [4,236 native
checks](EAST_E02_WEST_FOOTWAY_CLEARANCE.md) across s10.8–30.2, including
603 clear standing capsule locations, roughly 119 mm true kerb reveal,
and opposed barrier rays. This is floor/edge clearance only; it changes
no access and does not add length.

## Playtest acceptance

1. Mount the east route fixture once, preserve the same world/collider owner
   and keep both original outside stops. Do not nest multiple terrain hosts
   to bring in separately verified scenery. Port only optical dressing
   children where needed, with exact collision preservation.
2. Stock rider entry should prove exact expected asphalt owner, four wheel
   support, starting footprint/runout and inward-facing heading. For any
   recovery entry, prove occupied spawn declines and does not change the map.
3. Run the actual rider across the old/new seams at measured speed. Record
   checkpoint completion, wheel support, contact flags and barrier stops
   independently. Geometry passing does not certify ride feel; reaching the
   end does not override a strict floor or wheel issue.
4. Where repeatable, use one loaded native world with deterministic
   between-trial resets rather than separate concurrent full imports.
   Run the fast source preflight on the actual clean reviewed commit;
   it does not replace native, rider, rendering, or Android tests.
5. Do not sign, release, merge into the ordinary game, or ask for a user
   phone test until the planned verification and handoff are clear.

## Current artifact status

This source-only handoff contains the opted-in east map/wayfinding scenes
with independently verified native geometry and barrier collision.
Stock-rider traversal results need separate evidence before calling the
scene playable. No phone build artifact was generated from this revision.
