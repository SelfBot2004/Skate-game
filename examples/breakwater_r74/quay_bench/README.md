# Y44 marine repair bench service kits

Mount `QuayBenchServiceKits.tscn` at identity as a child of the existing
`MarineRepairTerrace.tscn` instance, or as its zero-transform sibling in a
Breakwater R7.4 review scene. Do not add a second terrace. The custom tray holds
an impeller and spare seal; a grease tin sits across the existing chest.
Everything stays on `WorkbenchTop` at Y 2.101 m, outside the existing
tool chest. World positions: tray (−459.98, 2.101, 255.76) and tin
(−461.17, 2.101, 255.76). The two objects are original SkateLab geometry
with shared low-segment meshes; no new third-party assets or texture downloads.

Static dressing only. This changes no route, terrain, doors, collisions, tools,
power or lighting. It does not unlock the repair terrace, ship access,
stunts or the existing reserved alignment.

After normal Godot import, run this targeted gate from the repository root:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/quay_bench_service_kits_gate.gd
```

The gate loads the real Y44 terrace and its existing imported chest. It checks
that both kits are fully inside the bench footprint, clear of the chest, seated
on the actual native workbench surface, and add no lights or collision.
This is not a full-district, visual, rider or Android device gate.
