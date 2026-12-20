# N04 footway: route the lower corner around the original crack

The lower draft now begins farther north, at an existing hard-edge vertex.
The new corner's 301 packed faces reach 5.199752%, below the 5.3% limit.
The footprint misses the original T-junction band by 3.577 mm and the
nearest lamp by 0.419100 m. Exact rational clipping finds zero projected
intersection with the original band, hard footway or caps. The old crack,
terrain and physical closures are unchanged.

The opt-in combined Godot replay passes 2,269 checks on 2,205 faces.
Both internal joins retain all 54 seam hits. Four outside controls pass
and the centre's previously unsupported point is supported by the draft.
These are separate collision masks. The whole-world terrain tie-in and
existing gate/stop sweeps must still pass before any route opens.

```sh
/usr/bin/python3 -B tools/breakwater_qa/n04_va_y04_s81_lower_corner.py --native-hard-pins --bypass-original-crack
/usr/bin/python3 -B tools/breakwater_qa/n04_va_y04_s81_lower_bypass_audit.py
N04_LOWER_BYPASS=1 godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/n04_s81_strict_combined_compact.gd
```
