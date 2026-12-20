# N04 / VA-Y04: rejected mixed support splice

**Native gate failed, so the scene disables automatic mixed installation.**
The test deliberately attempts the candidate in a disposable held instance.
It exits 1 with the rejection, rather than weakening or skipping the rim gate.

The test-only held specimen consumes the earlier exact s81 owner grid.
It retains **and mounts** the previously accepted s81 walk coupon
(rows 24–29) before trying the new, separate rows **12–16** section.
The new **1.44 m** strip is only the left 80% of the reviewed 1.80 m
return. The full-width rim does not meet the grade limit near the old
feather. This is not a completed link between the sections.

GDAL partitions the new **1.851165 m²** footprint into the original
macro and a small but real Arm3 west feather cut (**0.002253 m²**).
No original west footway, hard road, VA floor or kerb is cut. The
unassigned source gap at original row 16, lateral band 2 is
**59.650 mm outside this footprint with zero overlap**. It is excluded
from this specimen, not filled or marked solved for a later full tie.

In the held native host the proposed edge heights are taken from live
source rays, the two actual source shapes are clipped once, and both
source meshes retain their material. The existing macro owner alone
receives the new inset faces. The original walk coupon's collision
signature, gate, road/kerb, VA and stop collision must stay unchanged.
No default, threshold, Android build, openings or metre credit
changes. The actual path and larger unowned gap remain closed and
unverified.

Native mixed trial, Godot 4.8: 144 checks, 64 interior and 72 paired
rim samples, 629 unchanged collision signatures, 10 locked gate and
12 outside-stop hits before and after. Interior errors were under
0.000164 mm and actual candidate grade was 2.34335%. However, six paired
samples exclusively on terminal east rim edges 11–12 failed the unchanged
0.35 mm across 6 mm limit. The worst pair at X −80.092147827, Z
221.668670654 measured 0.324070 mm before and 2.943814 mm after.
The other failures include macro-to-macro pairs as well as mixed ones.
Source rim endpoint heights were not enough: the replacement chords span
old source triangle/owner breakpoints. The precise next engineering job is
to split those two segments at the old projected triangle boundaries and
assign the inserted rim vertices to their original source planes. The
rejection report records both sides of every failed pair.

For a reproducible engineering trial only, apply the adjacent
`n04-va-y04-s81-mixed-reproducer.patch` in a clean disposable worktree at
`007604532a9454b6aa4fb8e1c9564ffb5f8a5b15`. The patch is not installed.

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/n04_va_y04_macro_edge_source.gd | sed -n 's/^SOURCE //p' >/tmp/n04-s81-mixed-source.json
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_mixed.py /tmp/n04-s81-mixed-source.json --verify
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/n04_va_y04_s81_mixed_gate.gd
```
