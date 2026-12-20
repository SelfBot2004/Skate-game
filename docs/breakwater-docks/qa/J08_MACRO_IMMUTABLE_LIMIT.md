# J08 exact compact macro replay and immutable-face limit

Pinned source 9435357fd8bf53668db1250fc4fdb6f2a036a8aa and Godot
4.8.stable.official.6b1d9928d, fixed 60 Hz. No full host was started.

The 46 original ordered source faces reproduce all 13 full-host
protected Godot hit positions and normals exactly in the compact kernel.
The uninstalled once-per-face OGR replacement fails all 13 exact
signatures: zero holes in these 13 rays, worst height change
0.002861023 mm (ordinal 84), plus unequal normals even on exact height
hits. Wider numeric precision in the offline lift does not cure native
float32 triangulation. This outcome is in addition to the previously
reported degenerate and cutter overlap; neither is accepted.

The held road builder emits 132 exact float32 carriageway triangles
downstream of s394.25. Against their union, preserving the three sole
original macro witness faces *whole* would double-own:

| Original face | Asphalt overlap m² | Apron overlap m² | Kerb overlap m² |
| --- | ---: | ---: | ---: |
| 31767 | 1.187136717 | 0.214666767 (left) | 0.194765361 (left) |
| 31768 | 0.927432242 | 0 | 0 |
| 33082 | 1.622774905 | 0.418526739 (right) | 0.368071126 (right) |

Total asphalt overlap is 3.737343864 m². The inherited part names
LeftFootway/RightFootway here describe compact asphalt-side aprons,
not an approved pedestrian route. This is not a feather-only inverse
weld: simply leaving the three originals whole is not feasible for
the tested alignment and standard 7.30 m section. Do not trim asphalt
or move the as-built cap. A distinct coordinated alignment or a native
matched partition which preserves exact old support is needed.

Reproduce compact terrain with `godot --headless --path .
--disable-render-loop --fixed-fps 60 -s tests/j08_macro_compact.gd`
(expected exit 1 for rejected alternative). In an isolated checkout,
apply the unchanged first J08 source-face witness reproducer patch to
provide mounted.gd, then apply the [unapplied compact emitter patch](j08-compact-emitted-reproducer.patch)
and run the same Godot flags on
`tests/j08_macro_hard_mesh.gd`. The J08_METRIC_MESH marker emits the
road kernel footprint without mounting macro terrain. Pass that JSON
as the third argument to `tools/breakwater_qa/j08_macro_immutable_overlap.py`
after j08-native-macro-source.json and j08-native-macro-plan.json.
No road credit, cap changes, or route openings.

A third compact variant tested eight strictly nonoverlapping dyadic
witness coupons on the three protected source planes. All 13 still hit
the same projected source coverage and 5/13 return exactly the old
native position and normal; 8 differ (max Y 0.001907349 mm). The
non-coupon remainder is intentionally not modeled in this diagnostic,
so neither full coverage nor native restoration is demonstrated.
The generator is j08_dyadic_witness_coupon.py; keep as a diagnostic,
not an accepted replacement.
