# Breakwater Docks: road-link batch

This is the **complete inventory of gaps between staged portions of the same
road**, not a claim that links are ride-ready. It includes gaps smaller than
the 6 m quick-shortlist threshold. From **36 staged spans on 12 of 22 surveyed
roads**, there are **24 internal gaps totaling 823.85 m**. Road ends and
roads with fewer than two staged pieces are outside this inventory.

| Same-road gap disposition | Count | What to do |
|---|---:|---|
| Intersects a registered section hold | 16 | Keep held; assess its crossings, junctions or other reserved areas separately |
| Core road footprint blocked or invalid | 2 | Redesign the site, not just the kerb or pavement |
| Asphalt fits in plan; footway or outer edge needs redesign | 5 | Test local asymmetric or separated footways and keep protected props in place |
| Has an existing outer-capped N08 trial | 1 | Keep test-only; east path, drain and ride assurance are not complete |

The **25 junctions** and **52 crossing candidates** have their own held
records and are not included in the 24 links. No separate road has been
joined across a junction by this inventory.

## Directly actionable gaps

The columns below refer to the existing paved spans, not to different roads
being linked. The listed lamp blocks the nominal two-footway gap, sometimes
only after preserving the minimum 0.40 m reserve clearance.

| Road | Missing section | Nominal obstruction | Narrower options to test |
|---|---|---|---|
| N01 | s102.25–107.50 (5.25 m) | L-N01-04 | Keep plus-offset walk; redesign other side |
| N01 | s129.25–136.50 (7.25 m) | L-N01-05 | Keep minus-offset walk; redesign other side |
| N01 | s162.00–167.75 (5.75 m) | L-N01-06 | Keep plus-offset walk; redesign other side |
| N02 | s280.00–288.00 (8.00 m) | L-N02-10 | Plus-offset walk fits the actual gap in plan, but not a nominal full recut of both adjacent spans |
| N04 | s65.00–76.00 (11.00 m) | L-N04-03 | Minus-offset walk fits the actual gap in plan, but not a nominal full recut of both adjacent spans |

Plus/minus is relative to rising survey chainage; the sides alternate on
N01. Fixed or otherwise reserved props are not candidates for automatic
relocation. The two core-blocked cases are **E02 s79–96** (self-intersecting
offset profile in the WST15 area) and **N04 s26–35** (Y05 and nearby
reservations). All three existing intra-road E03 gaps, the E05 gap and all
three R401 gaps intersect explicit section holds. A flat straight slab or a
footway taper is not a valid fix in those corridors.

The [machine-readable inventory](../qa/road-link-inventory.json) records all
24 rows with exact chainage, section holds, nominal gap-only and combined
rebuild clearance results, and independent junction/crossing IDs.
A combined rebuild check includes the two existing pieces and their 1.25 m
terminal feathers; this is deliberately more conservative than reshaping only
the gap. Reject invalid polygons rather than ranking their clearances.

## Repeat

From the repository root:

```sh
/usr/bin/python3 tools/breakwater_qa/road_link_inventory.py --verify >/dev/null
/usr/bin/python3 tools/breakwater_qa/test_road_link_inventory.py
```

OGR may report self-intersections on rejected nominal footprints. The
dispositions repeat with both 0.10 m and 0.05 m station spacing. Sampling does
not validate macro-terrain cuts, actual cap footprints, drain grades,
collision, pedestrian access or rider performance. Add native evidence to
any built trial and leave the original scenes, production ledger and playable
build untouched unless the new link is separately approved.
