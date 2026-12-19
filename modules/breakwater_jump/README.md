# Breakwater Timber Jump — playable standalone module

Instance `res://modules/breakwater_jump/component.tscn` on a flat pad. This is a separate timber kicker-to-landing exercise, not a replacement for the existing concrete bank pair or map hero stunts. No trick, rail grind, camera cut or controller modification is required. It uses the original Breakwater ramp kit's `launch_kicker` and `mega_landing` components: project-original geometry made for Olly, free to use/edit/distribute in SkateLab per the kit README. No third-party textures included. Nonessential source frame colliders are intentionally not enabled.

## Site constraints

- Local +X is the ride direction; local y=0 is pad datum. Instance at unit scale, yaw rotation only. The landing geometry is deliberately reduced to 42% source height for this route; the collision transformation is baked into its vertices. No scaled physics nodes.
- Reserve a continuous level hardstand x=-20…38 m, z=±8 m minimum, with unobstructed overhead rider/camera envelope (keep roof/signs/etc above y=7 m). Isolate it from vehicle and pedestrian routes.
- Start marker x=-14 m supports the baseline Rider's 3 m/s rolling spawn toward +X. Keep the whole approach clear. Exit marker x=30.4 m, then 7.6 m of clear additional ground in the preview. A different spawn/controller needs its own flight tests. Braking should begin on the runout, not in the gap.
- Gap from lip (4.3457, 1.8196) to catch start (11.0781, 1.8922) is 6.7324 m in X. Catch is 12 m wide; launch is 5 m wide. Ground remains continuous below the gap. Visible front fascia blocks short attempts rather than allowing entry into the landing structure; maintain open side escape lanes beyond z=±6 m. A shorter/slower takeoff is not promised to land; skip the jump via the pad edge.
- No site placement selected: fit this envelope to a real R7.4 pad and test access/visibility again before adding to the live map. Do not install across roads or place on an uneven/raised curb.

## Reproduce

Copy this folder into an existing SkateLab checkout at `modules/breakwater_jump`. Component imports require only these files; preview and gate also use SkateLab's existing `res://scripts/rider.gd`. The preview scene supplies its own pad, camera, reset and arrow-key controls. The component itself does not create site ground or change game input.

```sh
godot --headless --editor --import --path . --quit
godot --headless --path . --disable-render-loop --fixed-fps 60 --script modules/breakwater_jump/gate.gd
godot --path . res://modules/breakwater_jump/preview.tscn
```

Verified with Godot 4.8.0 / SkateLab source ac189258663ff54ea7cfc9088d47e712a3dbc767. The gate interrogates both named physics bodies and tests actual unmodified SkateRider catch and runout. This is synthetic desktop physics QA, not Android performance, live map navigation, visual finish, grind support or a comprehensive speed envelope.
