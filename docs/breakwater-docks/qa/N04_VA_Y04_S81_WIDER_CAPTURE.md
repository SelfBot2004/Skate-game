# N04 s81 wider native source capture and lateral options

Read-only Godot 4.8.stable.official.6b1d9928d run used the real closed N04 trial
at b80c3105e80b82ec0ff488d630ee5c18bdd0b4ca. Exit 0 and 247 checks,
220 original perimeter hits, 10 existing gate hits, 12 exterior panel hits,
zero errors. The JSON's 245 is before the two export/write assertions, which are
included in the exact native log. Full exported triangles in x[-80.95,-79.25],
z[218.90,223.15]: 47 macro, 22 right feather, 22 right footway, 16 tie-in caps.

Using that exact source, the replacement strip can span z220.30–223.10 without
the previous straight return's excessive draft grade, by widening the macro side:

| Macro return x | Triangles | Peak 2D grade | Hard footprint overlap |
| ---: | ---: | ---: | ---: |
| -80.45 | 84 | 9.704% | 0 m² |
| -80.55 | 84 | 6.316% | 2.59e-15 m² |
| -80.65 | 82 | 4.336% | 0 m² |
| -80.75 | 74 | 3.821% | 3.54e-15 m² |

Prefer -80.65 of these two passing-grade draft profiles to take less land.
The cut still spans the measured 3.101815e-6 m² unsupported sliver, and the
two transverse end edges still need their own ties back to original native
planes without changing cap or hard-walk ownership. Only the read-only source
capture was mounted. There was no applied mesh, approval, opening or credit.

```sh
N04_VA_MOUNTED_EXPORT=/tmp/n04-s81-wider.json godot --headless \
  --path . --disable-render-loop --fixed-fps 60 \
  -s tests/n04_va_y04_s81_wider_source_faces.gd
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_exact_lateral.py \
  docs/breakwater-docks/qa/n04-va-y04-s81-wider-source-native.json \
  --z 220.30 223.10 --rim-x -80.45 -80.55 -80.65 -80.75 |
  cmp - docs/breakwater-docks/qa/n04-va-y04-s81-wider-lateral.json
```
