# Ship Out guarded stock-rider trial

**Uninstalled trial; no stock result.** Godot 4.8.stable.official.6b1d9928d
on 8338f01c8cb0d26a10fc6371fa629f9d419dfe04 timed out after 420 s
(exit 124) with its engine banner only and no assertion marker. It did
not establish a pass or fail for any stock movement.

The intended trial runs the existing full-host seam gate first. The two outside panels must
stop a swept capsule before and after temporarily disabling the two inside
panels. The test then spawns a fresh stock SkateRider at each approach and
feeds only steering and throttle towards the surveyed deck centreline. It
does not manipulate the stock controller, floor snap, pose or velocity after
spawn. The harness counts unsupported and off-deck steps separately and restores
both inner panels. The scripted inputs do not establish a mobile-playability
or route-release guarantee.

```sh
git apply --check docs/breakwater-docks/qa/shipout-stock-traverse-reproducer.patch
git apply docs/breakwater-docks/qa/shipout-stock-traverse-reproducer.patch
timeout 540 godot --headless --path . --fixed-fps 60 --disable-render-loop \
  -s tests/shipout_stock_traverse.gd -- --full-host
```

The published [patch](shipout-stock-traverse-reproducer.patch) is not applied; original opt-in guided traversal remains the only movement result. No installed scene, release,
road/footway credit, or barrier defaults change.
