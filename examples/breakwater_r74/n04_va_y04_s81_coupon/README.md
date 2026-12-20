# s81 original footway grading coupon

`N04VAY04HeldS81CouponQA.tscn` is opt-in and inherits the actual locked
N04/VA-Y04 review district. It uses the separate s81 owner-cell report's
1.296 m wide, 1.231792 m long coupon on old west walk rows 24–29.
It is not a full-width tied route. Do not add it to a playable export
or credit it as road/footway length.

The fixture checks original road/hold/gate readiness, samples the old
live floor under all candidate face centroids, and uses the existing
terrain clipper against the original footway triangles. Only the
original walk collider receives the replacement triangles. It retains
the original visual mesh node/material and all other shapes/objects.
The previous 4.88 m owner partition and the small unowned sliver are
not mounted by this fixture. A full-width portal tie still needs the
remaining mixed-owner transition and stock-rider gates.

To verify the actual changed mounted scene with the pinned engine:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/n04_va_y04_s81_coupon_gate.gd
```

The test compares all unchanged collision signatures and all physical
gate and stop hits before and after replacement, then checks surface
ownership and height inside the coupon and both sides of the rim.
