# N02: candidate held asphalt between the two native approaches

At the current surveyed baseline, the full-width-opportunity screen
returned no independent standard envelopes of at least 4 m. The
promising non-standard trial is s368.75–372.75 with a full 7.30 m
hard roadway, an isolated retaining kerb on its positive side, and
the ordinary 2.61 m footway and verge formation on its negative side.
Treat this as an offline candidate, not a replacement rule.

Including 1.25 m beyond each end, a positive 0.16 m kerb envelope
clears K3-20 by 0.417626 m, K3-07 by 0.543233 m and L-N02-13 by
0.556417 m. At 0.20 m the same section fails the unchanged 0.40 m
K3-20 clearance: it leaves 0.377744 m. The positive side is generally
+Z in this section. No outward footing or feather is approved; found
the kerb under the candidate hard and kerb area or reject it. The full
22.75 m gap is not independently clear: existing plans overlap the
lamp and fail the K3-20 buffer.

Use the existing [North Service closed host](../../../examples/breakwater_r74/road_batch/NorthServiceRoadBatchQA.tscn)
and its [native evidence](road-followup-native.json).
`NorthServiceN02S34750` (s347.50–355.25) and
`NorthServiceN02S37800` (s378.00–384.25) are the two old controls,
not proposed replacement geometry. Adapt the exact
[packed cut capture](../../../tests/n02_lamp12_join_gate.gd) and
[footprint comparator](../../../tools/breakwater_qa/n02_lamp12_join_footprint.py)
rather than borrowing the Lamp12 geometry. Verify all packed shapes,
the kerb backing and support-owner contact, both end stops, and all
original exclusions before any credit.

No native fixture, old barrier change, asphalt credit or route opening.

## Original full-host comparison

The [unchanged native capture](n02-inboard-original-native.json)
passed Godot 4.8 at fixed 60 Hz. It records 84 literal macro faces,
76 original road cap IDs, 40 physical two-way panel rays on the four
named stops, and ten original asphalt support samples on both sides.
All 45 columns across the three candidate stations and both allowance
ends hit the original macro owner as expected. No new collision was
mounted in this check.

```sh
N02_INBOARD_SOURCE_OUT=/tmp/n02-inboard-source.json godot --headless --path . \
  --disable-render-loop --fixed-fps 60 -s tests/diagnostics/n02_inboard_original_source.gd
```
