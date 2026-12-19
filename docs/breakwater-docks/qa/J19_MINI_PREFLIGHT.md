# J19 preflight: a turn fits in plan; a flat surface does not

All existing caps and holds remain. This test changes no scene, mesh,
default route, crossing or traffic.

The read-only sampler loaded E03 West, E03 Mid and E05 West separately,
retaining both physical caps in each. It took 66 vertical surface rays
at the three inward portals and 0.25 m further inside each fixture.
Actual centre heights are **0.648600 m north, 0.678300 m south and
0.620900 m east**. The greatest height difference is 57.4 mm; the
strongest straight portal-to-portal chord grade is 0.3433%.

A three-arm single asphalt footprint had room for all eight centreline
turn proxies (van and rigid freight across four turn directions) in each
planned option. The nominal kerb, 1.8 m footway and feather envelope kept
**1.5512 m** to K3-10, the nearest represented protected site. Those
are 2D circulation proxies, not swept traffic assurances or proof of
connected walk access. They use straight virtual leads only to measure
when a vehicle straddles the portal; the actual caps remain in place.

A plane through the three centre heights is only 0.3563%, yet **misses
asphalt edge heights by up to 77.99 mm and kerb/footway portal heights by
up to 97.24 mm**. Reject the flat weld. Next, carry forward the measured
asphalt crown and left/right kerb and footway roles, then solve a shared
J19 grade with exact matching portal cross-sections and one collision
owner. Check edge/slope continuity, approved pedestrian access and actual
swept wheel positions before changing any external hold.

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/j19_native_portals.gd >/tmp/j19-portals.log
/usr/bin/python3 tools/breakwater_qa/j19_mini_preflight.py /tmp/j19-portals.log --verify
```

See the [native and analytic report](j19-mini-preflight.json) and the
[network dependency screen](JUNCTION_CROSSING_DEPENDENCIES.md).
