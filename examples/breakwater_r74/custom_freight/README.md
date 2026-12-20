# Y02 freight equipment — visual-only QA

Mount `CustomFreightDressing.tscn` as an identity-transform sibling of `R74Terrain`, for example in a combined opt-in preview based on `BreakwaterR74PremadePass4QA.tscn`. This adds 16 in-repository model instances in 10 groups. It does not load on the default map. No new colliders, roads, swept-path approval, unlocked crossing, powered infrastructure or game/device performance claims.

Six groups sit at the outer edge of apron B. An unpowered plug rack is followed by bar returns, two twistlock bins and two short pallet stacks. Four further groups sit at the head of the existing western-freight steel rack. The placement excludes Y01, keeps the central operating lanes empty, avoids the reserved loading signage and retains the previous 21 western freight groups. All four source types are Tevy CC0 assets already in `art/bd04/freight`, with original conversions, hashes and source records retained. The runtime gate atomically requires surveyed Y02 bounds and original macro-floor ownership at all nine sample points per prop group.

- `/usr/bin/python3 tools/breakwater_qa/custom_freight_dressing_clearance.py`: source-driven footprint audit against survey keep-clear areas, pre-existing props, traffic geometry, access links and stunt reservations.
- `godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/custom_freight_dressing_gate.gd`: native Godot gate for the mounted scene; run after editor import. Append `-- --macro-only` to check native macro terrain plus prior western props without mounting the complete map.

Survey minima: 1.37028 m to another registered reservation, 0.59 m between new/prior prop groups, 0.44381 m to keep-clear strips. The native macro-only check (Godot 4.8.stable.official.6b1d9928d) recorded 171 checks without failures, 0.243366 mm maximum support error, and 16 model instances; all 21 prior freight groups remained. No full-map or vehicle-sweep certification is implied.
