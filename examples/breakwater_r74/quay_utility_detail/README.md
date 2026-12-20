# B11/B12 quay utility conduit

Mount `QuayUtilityDetail.tscn` at identity as a child of the R7.4 dockyard preview that already includes `MarineUtilityFacadeDressing` (Pass 3 or later). Four low-profile cable clips, conduit drops and junction-box covers visually supply the existing lights at B11 Power and Pump House and B12 Marine Stores. The north-wall positions are x −19.1, 4.8, 23.4 and 51.2 m, all against the existing z295 face. Covers are original Godot geometry, styled after the existing marine plate and rubber materials, with no imported assets, new licences or new GLBs; the existing lights and their credits are unchanged. This models A291/A292 at B11/B12, not an operating electrical network.

No collision, power, lighting, terrain, door or access changes. This is scenery for the restricted waterfront utility frontage; it does not open H04 or any shore-to-ship route. The earlier H04 fender candidate is intentionally excluded because the current terrain-only macro formation is not a demonstrated continuous vertical mounting wall.

From repository root after normal Godot import:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/quay_utility_detail_gate.gd
```

The native gate compares the exact same mounted Pass 4 map before and after dressing, checks each attachment against the named facade collider and checks unchanged walkway probes, body identity and lack of active lighting. It is not a visual render or Android performance check.
