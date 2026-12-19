# Closed E02 road preview: working-port street furniture

Open `res://examples/breakwater_r74/BreakwaterR74E02FurnitureQA.tscn`
for an opt-in view of the E02 WST15 bypass with roadside furniture.
The wrapper keeps its own one inherited macro terrain. Do not stack
this scene inside the main district terrain or the original two-section E02.

On the same eastern maintenance verge, place three port lamp assemblies
at stations 68, 97 and 127 m, two square inspection covers at 74 and
116 m, and two recessed covered channels at 101 and 134 m. The grade
comes from the installed terrain, not an absolute guessed elevation.
These verge fittings are outside both hard footways. Their tops follow
the sampled substrate; they do not install a grate into the rideable
road, open the WST15 yard, implement functional drainage, or change
the placement/purpose of any stopping barrier. The lamp poles have
compact collision; the four castings remain non-solid. No active
traffic signals or lights are implied.

[Asset credits and model checksum](../../../../art/bd04/roadside/CREDITS.md).

Run from the repository root after Godot imports:

```sh
godot --headless --editor --import --path . --quit
E02_FURNITURE_NATIVE=/tmp/e02-furniture-footprint.json godot --headless \
  --disable-render-loop --fixed-fps 60 --path . -s tests/e02_east_furniture_gate.gd \
  >/tmp/e02-furniture.log
/usr/bin/python3 tools/breakwater_qa/e02_furniture_layout.py \
  /tmp/e02-furniture.log /tmp/e02-furniture-footprint.json
```
