# K3-16 north bend guard dressing (closed QA)

Optional visual-only node for the closed K3-16 extension. The stop and bowl guards
remain physical collision geometry owned by the existing closure. This small
original asset adds brushed fasteners, a single enamel 10 km/h / SHARED PATH
plate, and small amber edge reflectors. It deliberately adds no visually
identical copy of existing N02 or H03 closure labels. No downloaded art, road
markings, movable props, opening logic or new collider.

Instance `K316BendGuardArt.tscn` as a sibling of `R74Terrain` in the closed bend
scene. It discovers active, non-disabled BoxShape3D guards tagged
`k316_bend_terminal_guard` or `k316_bend_bowl_guard` inside the same scene,
mounts to the lane-facing side, and rejects missing or undersized blockers.
Nothing is placed in the pavement, feather, crossing, or braking reserve.

Native checks, including artwork bounds inside the physical guard and exact
A/B comparison of rays over both guard faces:

    godot --headless --path . --disable-render-loop --fixed-fps 60 --script tests/breakwater_r74_k316_bend_art_gate.gd -- res://examples/breakwater_r74/BreakwaterR74BendQA.tscn

Without a scene argument the same checks run on the deterministic representative
fixture. These checks establish geometry containment and no native contact
change; they do not certify terminal sight distance, skid performance, Android
quality, live access or release. The offline art/route sheet is a mesh review,
not a gameplay screenshot.
