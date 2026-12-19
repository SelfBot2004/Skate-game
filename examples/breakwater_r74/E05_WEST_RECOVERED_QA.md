# E05 West recovered private geometry
Overlay these three source files onto the restored CP22 scene tree. The optional
BreakwaterR74E05WestRecoveredQA scene inherits BreakwaterR74N04QA; no existing
project setting, scene, collision resource or route selection is replaced.
The override cuts only the new local shape from the existing macro formation.
Both ends retain layer-1 physical guards. No through access, gameplay, traffic
control, junction or crossing is introduced.

Test with Godot 4.8:
`godot --headless --disable-render-loop --fixed-fps 60 --script res://tests/e05_west_recovered_gate.gd`
Independent planar survey, using Python GDAL:
`/usr/bin/python3 fit_reserves.py docs/breakwater-docks/R7.1`
This is geometry/physics-query proof, not ride certification or Android QA.
