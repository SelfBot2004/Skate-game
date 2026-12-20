# W404: candidate to connect two existing pedestrian arms

The 8.25 m gap at s150.75–159.00 is a better next connection than
another detached footway. The tested 38.75 m and 27.00 m arms plus
this gap would make 74.00 m of continuous closed preview, not a public
route. The plan uses the original 90° turn at s153 and keeps the
existing 2.50 m clear width. Its deck-only grading screen peaks at
1.495%; the guarded formation is 24.750 m², on land, and clears the
nearest of 2,545 non-owner guard shapes by 6.801 m.

This is a [plan and deck-only screen](w404-miter-priority.json).
The old 1 m feathers on the inside edges are the only original
surfaces that an initial coordinated join should propose to replace.
Do not overlay them with a second owner or assume their actual emitted
triangles are the nominal geometry. The original outer holds at
s112.22 and s185.78 stay closed. The inner holds near s150.53 and
s159.22 must not be removed in production; any temporary removal is
limited to an isolated trial with alternate closure validated first.

Start the native survey from
[`WestFootwayQA`](../../../examples/breakwater_r74/west_walk/WestFootwayQA.tscn)
and [its existing gate](../../../tests/west_footway_gate.gd). Capture
literal hard and feather faces, both near panels and reachable positions
at the unchanged outer panels. Establish a single-owner ring and exact
old-plane and barrier parity before trying both walking directions in
the 90° corner. No native fit, approved walking route or metre credit yet.

The [source capture script](../../../tests/diagnostics/w404_native_source_capture.gd)
and unmodified full host passed on Godot 4.8 at fixed 60 Hz. The
[reduced native source](w404-native-join-source.json) pins 172 local macro
faces, all four actual W404 panels and the 94 original cap IDs. All 279
old W404 cut outlines and four panel footprints match the tracked prior
capture exactly. Each hard endpoint contributes 11 literal XYZ
vertices; the candidate overlaps exactly four fade strips (3.00 m²)
at each end and no old hard cut or captured native road cut. The
closest unchanged inside panel is about 0.130 m from each end of the
proposed formation. This is a literal ownership input, not a built
join or a repeated walking gate.

Mount the original opt-in scene with a fresh temporary output:

```sh
W404_SOURCE_OUT=/tmp/w404-original-source.json godot --headless --path . \
  --disable-render-loop --fixed-fps 60 -s tests/diagnostics/w404_native_source_capture.gd
/usr/bin/python3 -B tools/breakwater_qa/w404_native_join_screen.py /tmp/w404-original-source.json
```

Replay the plan screen from the repository root:

```sh
/usr/bin/python3 -B tools/breakwater_qa/w404_miter_priority.py
```
