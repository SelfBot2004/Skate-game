# Breakwater Docks: connected road and junction previews

This pass closes gaps in the surveyed layout without promoting test scenes to
the playable game. Each row below is a separate opt-in Godot fixture. Do not
load them together as additive terrain; they inherit their own macro terrain.
All junction and crossing reservations remain protected in the ordinary map.

## Verified road links

| Location | Added hard road | What changed |
| --- | ---: | --- |
| [N02 lamp splice](../../../examples/breakwater_r74/n02_join/README.md) | 8.00 m | Two older hard roads now form one 82 m closed strip; 7.3 m asphalt, narrow lamp-side maintenance apron and full opposite walk. 3,847 native assertions, four retained physical caps. |
| [N04 Y05 access area](../../../examples/breakwater_r74/n04_join/README.md) | 9.00 m | Continuous 48 m strip around Y05, preserving the separate VA-Y04 vehicle access. 6,649 native assertions, six outer panels still in the fixture. |
| [N08 reserve approaches](../../../examples/breakwater_r74/n08_west_shift/CROSSING_APPROACHES.md) | 6.50 m | Extended both ends of the 58 m preview to 64.50 m while retaining PC49 and PC24. Exact native formation checks and physical barrier sweeps passed. Strict stock remains 3/4. |
| [E01 customs frontage](../../../examples/breakwater_r74/e01_customs_join/README.md) | 6.00 m | Joined two existing stretches into 54.75 m of continuous closed road. 2,219 native checks, 44 physical barrier stops, original outer panels and actual footways preserved. |
| [N08 J06-side approach](../../../examples/breakwater_r74/n08_j06/README.md) | 4.00 m | Extends the separate southern N08 preview to 58.50 m with a tapered maintenance apron at the fixed lamp. 6,210 native comparisons and 44 cap stops passed; J06 and J15 stay held. |
| [E01 linked east quay](../../../examples/breakwater_r74/e01_quay_join/README.md) | 3.00 m | Combined the Customs join and the former east gap into a single 73.75 m continuous closed route. Whole scene passed 3,651 checks; original far barriers passed 40 bidirectional ray and capsule tests. |
| [E02 lower dock link](../../../examples/breakwater_r74/e02_lower_join/README.md) | 5.25 m | Joined s10–31 into 21 m of continuous E02 beside the protected J16 and J17 footprints, preserving the 73.75 m E01 trial in the same east scene. 4,208 native checks, 313 duplicate-floor exclusions and 40 outer cap ray/sweep checks. |
| [N05 welfare approach](../../../examples/breakwater_r74/n05_welfare_bounded/README.md) | 5.50 m | One bounded eastern approach, not a through join. 14,823 assertions passed; the unrelated cargo box's exact authored pose was retained after nine live support checks. The western alternative stays excluded. |
| [E03 workshop link](../../../examples/breakwater_r74/e03_w6_join/README.md) | 11.00 m | Joined s198.75–253.50 into 54.75 m of closed E03. A local offset kept 0.642 m clear of W6-B21. All 5,274 native checks passed and both original outer stops stayed in place. This is a separate preview, not an E01/E02 connection. |
| [E06 P72 workshop approach](../../../examples/breakwater_r74/e06_p72_approach/README.md) | 9.00 m | Extended the separately capped workshop road to 35.75 m continuous. All 4,024 native checks passed; its original furniture remains and the new physical end stops before the P72 driveway. |

The [chainage ledger](road-link-pass-progress.json) excludes reprofiled
overlaps, half-width surfaces and shared junction grade pads. N04 stock tests
hit all 30 scripted goals with no wheel-ray misses, but only 11 met strict
contact requirements; N04 is not approved to ship. N02 clearance and geometry
passed, but no equivalent stock-rider claim is made.

## Junction work

- **J07:** [Capped south-half N02 approach](../../../examples/breakwater_r74/j07_half_approach/README.md).
  The 15.75 m grade proof includes a modelled kerb and a 1.8 m footway.
  3,266 native checks passed; the full bend and E02 are still held by
  PC03/PC35 and the nearby skate routes. No full-width road metres counted.
- **J19:** [All three arms are physically tied together](../../../examples/breakwater_r74/j19_three_arm/README.md)
  inside a single capped preview: E03 West, E03 Mid and E05. All **1,562**
  native checks passed, including **507** single-owner seam probes and 30
  physical guard interceptions at the three original outer stops. Maximum
  measured change across any 16 mm seam pair was 0.472 mm. No road metres are
  counted again for the pre-existing approaches.
- **J20:** [E06 workshop tie](../../../examples/breakwater_r74/j20_preview/README.md).
  The existing E06 strip joins the new graded workshop pad inside this
  separate preview. All 169 seam probes found one floor, with a maximum
  0.024 mm change across a 16 mm pair. All 22 outside barrier rays passed;
  both E03 arms remain capped. No centreline length counted again.
- **J22:** [East-half approach and footway](../../../examples/breakwater_r74/j22_east_grade/README.md).
  A 19.25 m bounded approach witness preserves PC36, PC40 and W404. It is not
  a complete T or drivable join. Native comparison passed 3,374 checks,
  including 20 swept stops.
- **J23:** [Shared R401/R403 path around the industrial turn](../../../examples/breakwater_r74/j23_pad/README.md).
  A single 128.5 m² asphalt pad retained all outside screens and continues to
  protect W402. 1,824 native checks and 198 bidirectional barrier rays passed.
  Not a stock rider or vehicle approval.

- **J25:** [Shared R401/R405 asphalt throat](../../../examples/breakwater_r74/j25_pad/README.md).
  One 280.6 m² asphalt pad replaces independent overlapping candidate
  alignments. 1,754 native checks and 132 barrier ray strikes passed.
  PC44/PC45, heavy-vehicle swept paths and access operation remain held.

No tests here qualify an Android build, a public crossing opening, proper
drainage, or full stock riding. For prior work see
[road completion pass](ROAD_NETWORK_COMPLETION_PASS.md).
