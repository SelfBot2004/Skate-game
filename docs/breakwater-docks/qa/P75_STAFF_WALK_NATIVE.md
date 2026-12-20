# P75-W: 21.5 m of verified closed footway

Standalone opt-in survey interval s2.00–23.50 along P75-W, with
2.00 m clear width and two physical end barriers. This adds no road
centreline, crossing release, driveway connection or public access.
The default dockyard and playable build are unchanged.

The GDAL screen checks the 49.88 m² formation against 2,547
reservations. It is wholly within the land polygon. The closest
planned reserve is P73 at 0.537357 m, and the existing P75 driveway
barrier is 13.517795 m clear on the authored plan. The stop footprints
stay within the closed formation.

The warmed exact full-map Godot test ran at 60 Hz and passed all
3,138 checks. It verified 1,376 deck/kerb rays, 56 physical end
barrier rays and four capsule sweeps. Maximum deck height error
was 0.001492 mm and maximum longitudinal grade 0.566%.
Before and after, 80 road holds, 1,182 approach and side rays,
120 roadway rays, 41 gatehouse rays, 30 physical P75 barrier rays
and 12 court rays stayed unchanged. This is closed collision
evidence, not a visual, stock-rider or Galaxy A15 check.

```sh
/usr/bin/python3 -B tools/breakwater_qa/p75_staff_walk_screen.py
godot --headless --path . --disable-render-loop --fixed-fps 60 \
 -s tests/p75_staff_walk_gate.gd
```

[Plan screen](p75-staff-walk-screen.json) and
[native report](p75-staff-walk-native.json).
