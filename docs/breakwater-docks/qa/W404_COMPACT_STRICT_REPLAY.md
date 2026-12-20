# W404 exact exterior: two distinct blockers reproduced

Pinned handoff 7c64a531. The 172 baseline local macro triangles are in
docs/breakwater-docks/qa/w404-native-join-source.json, produced by the
original tests/diagnostics/w404_native_source_capture.gd and reducer
tools/breakwater_qa/w404_native_join_screen.py. The 183 clipped residuals
are produced by w404_emit_held_miter.py using that tracked source.

From the exact repository root:

    d=$(mktemp -d)
    cp tests/diagnostics/w404_compact_strict_replay.gd "$d/probe.gd"
    printf 'config_version=5\n[physics]\n3d/physics_engine="GodotPhysics3D"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$d/project.godot"
    /usr/bin/python3 -B tools/breakwater_qa/w404_emit_held_miter.py docs/breakwater-docks/qa/w404-native-join-source.json > "$d/candidate.json"
    cp docs/breakwater-docks/qa/w404-{native-join-source,full-miter-collision-rejected}.json "$d"
    godot --headless --path "$d" --fixed-fps 60 --disable-render-loop -s probe.gd > "$d/probe.log"
    PYTHONPATH=tools/breakwater_qa /usr/bin/python3 -B tools/breakwater_qa/w404_compact_strict_report.py docs/breakwater-docks/qa/w404-native-join-source.json docs/breakwater-docks/qa/w404-full-miter-collision-rejected.json "$d/candidate.json" "$d/probe.log" > "$d/report.json"

The same-source local rebuild passed 17/17 exact original rays. The 183
clipped faces reproduce the differences on all 16 probes whose baseline
hit is one of the six clipped source faces. All six have positive overlap
with the required 2.50 m clear deck, hence retaining them as an unchanged
underlay is incompatible with single projected ownership. Letting
retained literal face 14359 become the deck there forces at least 6.87%
grade along the west deck edge to the literal hard pin, not a
5.3%-bounded solution. Nominal rim points on all six source planes need
non-representable binary32 heights, so simple Y rounding by itself is
not an exact fix.

The 17th full-host delta is the unedited 14950/14951 shared edge. Both
the local source and clipped residual agree at that ray. Mounting
only the two unchanged original faces and reversing insertion order
flips the chosen face and changes only the normal by exactly the
full-host magnitude. Isolated ordering can select the old 14951 normal
but does not establish that BVH traversal will honor insertion order
in a different full mesh. Keep both literal triangles unchanged; an
independently stable ordering within the full scene was not proven.

No full game or barrier was mounted or changed, no cut accepted, no
route opened, and no path length claimed.
