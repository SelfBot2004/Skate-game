# H03 closed bowl finish

Native Godot ShaderMaterial, no physical surface edits. `H03BowlFinish.tres`
uses triplanar aggregate at steep slopes, irregular poured-course tone changes,
meter-scaled faint joints, lower-wall deposit variation and localized dry-wax
polish. The CC0 concrete and painted-metal source textures are unchanged
copies from the already credited Phase 22 kit; see
`art/bd04/phase22/SOURCES.md`. Original shader.

In the closed H03 scene apply the concrete material as the `H03Bowl`
MeshInstance3D's override. Do not move vertices, change colliders, add
standalone ride objects, or infer a coping location merely from a height
contour. The companion steel/patina resource, `H03CopingFinish.tres`, is only
for an independently surveyed render face or an explicit author-approved
vertex mask in a future option. No coping is automatically generated
on the current continuous rim. Both coping switches are off on the floor.
A muted 62 mm inspection datum from X −164.181 to −164.119, Z 189–199,
is painted directly into the far-east concrete shader. It is entirely inside
the present boundary and far from west rollouts, casts no raised edge,
does not affect metalness, and has no surfacing/structural meaning.

Godot 4.8 headless candidate material gate: 2,386 checks, 1,188 exact native floor
ray pairs, 379 unchanged collision shapes plus exact visible mesh data.
This is real scene resource and native physics evidence, not a GPU viewport
capture, release, coping install, new safe route, or phone performance test.

    godot --headless --path . --disable-render-loop --fixed-fps 60 --script tests/breakwater_r74_h03_finish_gate.gd -- res://examples/breakwater_r74/BreakwaterR74H03BowlQA.tscn
