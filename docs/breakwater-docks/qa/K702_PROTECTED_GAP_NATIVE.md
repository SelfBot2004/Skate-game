# K7-02: 2.50 m floor connection behind all four original panels

The opt-in `K702InteriorJoinClosedQA` host inherits the existing
27.50 m western piece and 22.50 m eastern piece. The new 3.50 m-wide
deck and kerbs fill stations s255.11301329180446–257.61301329180446
at world z342, connecting **52.50 m of floor geometry**. Both
interior and both outer panels remain exactly as before, so the full
length is not traversable in this fixture.

In Godot 4.8 at fixed 60 Hz, all **586 native checks** passed. All
18 old interface vertices were literal matches. The gate checked
160 deck/kerb contacts, 160 unchanged substrate hits behind the new
surface, 28 two-sided seam rays, 40 original panel rays, 70 original
floor rays and all 80 original road closures. The largest new deck
height delta was 0.000237 mm. No new vertical end faces or extra
barriers were added.

The [footprint screen](k702-protected-gap-plan.json) checks 2,580
original planned and captured guard shapes. The generous end/side
allowance clears PC25 by 2.219 m; neither projected hard seam shares
positive area with an old deck. The wider production scene is unchanged.

Credit is **2.50 m of held footway only**. This is not a walking,
rider, Android or playable-release approval. The next separate
operation would need to prove alternate closure before testing
through-traversal; do not remove the original guards in this fixture.

[Full native result](k702-protected-gap-native.json).

```sh
/usr/bin/python3 -B tools/breakwater_qa/k702_protected_gap_plan.py
godot --headless --path . --disable-render-loop --fixed-fps 60 \
 -s tests/k702_protected_gap_gate.gd
```
