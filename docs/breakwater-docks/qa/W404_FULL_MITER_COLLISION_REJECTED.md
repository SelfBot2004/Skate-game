# W404 held corner: collision fits; exact old support does not

The 8.25 m miter was rebuilt from all 22 captured hard-interface
vertices. Its projected formation is 24.75 m², with no holes, excess
or second owner in the [independent packed screen](w404-independent-owner-audit.json).
Maximum deck-only grade is 1.495%. The isolated Godot kernel passed
4,728 checks, including 28 seam observations and 56 two-way rays at
copies of the four original panels. The copies were not the live
originals.

The [full dockyard collision trial](w404-full-miter-collision-rejected.json)
used the actual original WestFootwayQA host, kept all 94 original
panels and replaced only original fade geometry and nine separately
pinned macro sources in that running test process. Across 5,275
checks, 17 of 177 original outside signatures changed. No new deck
ray was missing and the originals were still the same first-hit owner.
The largest elevation change was 0.000954 mm and the largest normal
vector difference was 0.000000358. Geometry tolerances were not relaxed
to explain or pass this result.

Six altered original ordinals were among the nine clipped source
faces; at one untouched source ordinal (14951) only the normal
changed, not hit elevation or owner. A [same-source control](w404-uncut-macro-control.json)
reconstructed only the original macro collision resource using the
same 35,470 faces in identical order. All 604 checks passed, including
all 177 outside signatures and 94 old panels. The resource replacement
alone does not reproduce the changes. The clipped mesh or its effect
on native collision lookup still needs an exact fix. Do not move the
old panels or bypass this gate.

This is a repeatable **rejected**, collision-only candidate. The
original host files and visuals were untouched, no route opened, and
none of the proposed 8.25 m appears in the footway ledger.

```sh
/usr/bin/python3 -B tools/breakwater_qa/w404_emit_held_miter.py \
 docs/breakwater-docks/qa/w404-native-join-source.json >/tmp/w404-candidate.json
/usr/bin/python3 -B tools/breakwater_qa/w404_verify_native_join.py \
 docs/breakwater-docks/qa/w404-native-join-source.json /tmp/w404-candidate.json
W404_CANDIDATE=/tmp/w404-candidate.json godot --headless --path . \
 --disable-render-loop --fixed-fps 60 -s tests/diagnostics/w404_full_collision_trial.gd
```

Exit 1 is expected on this pinned trial: it indicates unresolved exact
exterior support, not a crash or permission to open the route.

To replay the uncut control, use the same candidate input and add
`W404_UNCUT_ONLY=1` to the Godot command. No candidate parts are
loaded into the scene in that arm.

The separate compact gate expects a disposable Godot project containing
the emitted JSON at `res://candidate.json` and a copy of
`tests/diagnostics/w404_compact_miter.gd`. It is deliberately not loaded
by the full host or shipped in the playable project.
