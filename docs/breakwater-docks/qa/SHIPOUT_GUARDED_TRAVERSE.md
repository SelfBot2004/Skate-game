# Ship Out guarded traversal

This headless test mounts the existing opt-in Ship Out host. The original
native seam checks must pass first. In this test instance only, a 0.44 m
diameter capsule sweeps both outside panels before and after temporarily
disabling the two inside panels. It then tries the deck centre in both
directions at fixed 60 Hz, with direct motion and ray witnesses on the three
designated deck owners. Both inside panels are restored before exit.

```sh
godot --headless --path . --fixed-fps 60 --disable-render-loop \
  -s tests/shipout_guarded_traverse.gd -- --full-host
```

This is guided capsule QA, not stock skating or character-controller
validation. No map, panel defaults, road/footway credit or route approval
change.

The [full-host result](shipout-guarded-traverse.json) passed 432 assertions and 12 outer-panel capsule sweeps, retaining all 80 original road caps. Each direction had 256 supported steps, with no obstruction. Both inside panels were restored.
