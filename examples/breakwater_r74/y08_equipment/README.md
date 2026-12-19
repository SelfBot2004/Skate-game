# Y08 isolated calibration service set

Six original meshes from the northern service strip: painted steel isolator cabinet, smaller load-cell junction cabinet, enclosed surface cable duct, sealed calibration-spares chest, and two cast-concrete corner blocks. Recesses, hinge/latch details, steel caps and concrete shoes are modeled, not image decals. Seven opaque material batches, plus two inactive information labels; no external assets, interactive electrical controls, traffic, or additional access.

Instance `Y08IsolationEquipment.tscn` as an identity sibling of `R74Terrain` and `Y08ClosedYardHolds` only. The source places everything within x[-178.15,-169.65], z[153.46,156.55]; inflation includes 100 mm per body for rotated corner-block checks. Reserve is +0.600 m from the test vehicle swept width. Keep the current queue envelope, B10 staff route and PC37 holds unchanged.

Godot: `godot --headless --path . --disable-render-loop --fixed-fps 60 --script tests/breakwater_r74_y08_equipment_gate.gd -- res://examples/breakwater_r74/BreakwaterR74WeighbridgeQA.tscn` (112 checks: 90 native ray hits, 12 capsule hits, 6 clear 12 m rigid specimen sweeps and 4 layout/mesh checks). Existing Y08 closure gate remains 1,066/1,066. These are scene collision/access-isolation checks, not traffic operations or physical-device performance.
