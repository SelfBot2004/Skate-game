# R404 freight approach trial

This opt-in scene adds a 4.45 m hard section of the 7 m surveyed R404 freight approach (s22.50–26.95, formation s21.25–28.20), with compact maintenance verges and two physical closures. It offsets the short, straight formation laterally by 1.70 m in plan; this preserves the planned P06 walking reserve and the PC52 crossing hold and takes no credit for adjoining chainage. It is not a joined road, through footway, or opening approval. Nothing changes the default scene, previous approaches, or rider tuning.

Run from the Godot project root after importing resources:

```sh
R404_FREIGHT_SHAPES=/tmp/r404-shapes.json godot --headless --disable-render-loop --fixed-fps 60 --path . --script res://tests/r404_freight_approach_gate.gd
/usr/bin/python3 tools/breakwater_qa/r404_freight_approach_footprint.py /tmp/r404-shapes.json --verify
```

For footprint replay without loading the full physics scene, append `-- --cut-only` to the Godot command before running the OGR audit. That mode emits witnesses but does not count as a native collision pass.

The native test samples the exact asphalt and verge heights, physical barrier rays and bidirectional capsule sweeps. The separate OGR audit checks the emitted formation, full-width asphalt and cap polygons against protected ground footprints. These checks are not stock-rider, mobile, or visual clearance.
