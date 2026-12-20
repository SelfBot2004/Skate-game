# N04 s81: hold the footway, move both returns

A replay against the previously extracted native triangles found a straight chord
inside the proposed replacement footprint from the fixed footway to each return.
Any continuous triangle surface with planar gradient at most 5.3% must satisfy
`abs(rise) <= 0.053 * plan_distance` on that chord, regardless of interior vertex
heights or fan triangulation. The witness coordinates and original face indices
are recorded in `n04-va-y04-s81-bypass-bounds.json`. These are sampled
certificates of rejection, not an exhaustive optimization or fresh native mount.

| Outline | South chord | North chord |
| --- | ---: | ---: |
| Original lock | 8.282% | 11.104% |
| Absorb faces 8/11 | 8.282% | 11.960% |
| Absorb faces 8/10/11 | 8.282% | 14.987% |

The south macro return alone is short by 14.698 mm of allowable rise at its
existing plan distance. At unchanged endpoint elevations it needs at least
0.277 m more distance on that chord. The original north return is short by
21.924 mm, or 0.414 m more distance at unchanged elevations. These requirements
are in addition to the previously measured grade *along* the rim. A north-only
pocket, new interior fan, or local feather smoothing cannot repair either fixed
endpoint pair. A wider capture is still required to choose new return points;
these distances do not authorize widening under the retained walk.

No collision, cap, playable route, or ledger change. The stored source baseline
again confirms 10 gate and 12 outside panel hits, without remounting the district.
