# Breakwater district review

Open **BreakwaterDistrictReview.tscn** directly in Godot, then use the five named
tabs (or Q/E). It opens one combined map and one camera. Camera changes do not
move geometry, create extra collision, start a rider, unlock a gate or add
anything to the game’s map picker. Blank sections have not been imported.

1. District: look for adjacent but still disconnected work zones.
2. E01: inspect the road apron and the held crossing.
3. K3-16: inspect both ends of the west walkway and continuous bowl guard.
4. H07: examine the terrace and retained recovery limits.
5. Y04: inspect the workshop and the apron stopping short of N04.

Desktop review only. The headless station gate verifies scene construction,
selection fields and camera aim, not evaluation of rendered visuals.

```sh
godot --headless --path . --disable-render-loop --script tests/breakwater_r74_district_review_gate.gd -- res://examples/breakwater_r74/BreakwaterR74ClosedSectorsQA.tscn
```

For the separate guarded bend candidate, open **BreakwaterBendReview.tscn** and
select **Bend QA** (or press Q from District). The additional sixth angle is not
added to the earlier review scene or the map picker. It shows the continuous
test paving, held bowl branch and cap ahead of N02 / PC12. It does not certify a
crossing or an unrestricted, through ride. The stage gate checks the stationary
camera and the four registered route control points in its frame.

```sh
godot --headless --path . --disable-render-loop --script tests/breakwater_r74_bend_review_gate.gd
```

The optional evidence pipeline exports actual scene mesh coordinates and renders
them offline, with simplified materials. It is not a game viewport or a phone
test:

```sh
out="$(mktemp -d)"
godot --headless --path . --disable-render-loop --script tools/breakwater_qa/export_bend_review_geometry.gd -- "$out/geometry.ndjson"
blender -b -t 4 -P tools/breakwater_qa/render_bend_review.py -- "$out/geometry.ndjson" "$out"
python tools/breakwater_qa/label_bend_review.py "$out"
```

## H03 construction viewer

Open **BreakwaterH03Review.tscn** and select **H03 Bowl** (or Q from the district
station). This seventh review angle is opt-in. Neither existing review scene,
game menu, nor any rider start changes. The caption keeps the bowl and separate
H03D access held. Headless camera checks verify that the native bowl and guard
exist, all surveyed points fit the viewport, live Dock practice remains separate,
and 25 interior H03D columns remain void. The test does not certify all possible
routes, grade, braking, or phone quality.

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 --script tests/breakwater_r74_h03_review_gate.gd
```

To reproduce the offline illustration after editor import:

```sh
qa=tools/breakwater_qa
out="$(mktemp -d)"
godot --headless --path . --disable-render-loop --script "$qa/export_freight_review_geometry.gd" -- \
  res://examples/breakwater_r74/BreakwaterR74H03BowlQA.tscn "$out/geometry.ndjson" -244 150 -148 239
python "$qa/prepare_whole_offline.py" "$out/geometry.ndjson" "$out/approx.ndjson"
blender -b -t 4 -P "$qa/render_freight_review.py" -- "$out/approx.ndjson" "$PWD/$qa/camera-h03.json" "$out"
# Pass the min_y, low_x, low_z printed by prepare_whole_offline.py.
python "$qa/label_h03_review.py" "$out" --depth -5.291 --deep-x -183 --deep-z 194
```

## Whole district construction viewer

Open **BreakwaterWholeDistrictReview.tscn** directly. The same closed terrain
assembly now exposes nine framed inspection stations; the additional **LU02**
and **W6** tabs show the dispatch pad and held footway seam. No game menu entry
was added. All closures remain physical; the review raises no implication of a
through route, feature readiness, or on-device performance. The earlier
review scenes keep their original targets and control counts.

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 --script tests/breakwater_r74_whole_review_gate.gd
```

Generate the offline aggregate visual with the shared export and renderer after
editor import; it preserves geometry but uses representative matte surfaces
and light, not native runtime GPU materials:

```sh
qa=tools/breakwater_qa
out="$(mktemp -d)"
godot --headless --path . --disable-render-loop --script "$qa/export_freight_review_geometry.gd" -- \
  res://examples/breakwater_r74/BreakwaterR74WholeDistrictQA.tscn "$out/actual.ndjson" -550 -132 130 382
python "$qa/prepare_whole_offline.py" "$out/actual.ndjson" "$out/approx.ndjson"
blender -b -t 4 -P "$qa/render_freight_review.py" -- "$out/approx.ndjson" "$PWD/$qa/camera-whole-review.json" "$out"
python "$qa/label_whole_review.py" "$out"
```

## N02 closed road viewer

Open **BreakwaterN02Review.tscn**, then pick **N02** or press Q from District.
It uses the generated road bounds to frame the carriageway and footways. The
other nine review stops retain their previous behavior. Neither traffic nor
PC12 is opened and no game menu switch is registered.

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 --script tests/breakwater_r74_n02_review_gate.gd
```

For an offline representative review, export meshes with
`tools/breakwater_qa/export_freight_review_geometry.gd`, compute anchors and
framing using `prepare_n02_offline.py`, then pass its `approx.ndjson` and
`n02-cameras.json` to `render_freight_review.py`. Assemble the captioned
image with `label_n02_review.py`. Inspect materials in the actual engine;
this illustration deliberately does not simulate the runtime asphalt shader.

## B10 / Y08 closed weighbridge viewer

Open **BreakwaterWeighbridgeReview.tscn** and select **B10 / Y08** (or Q
from District). The eleventh stop frames the retained B10 office and
the held yard from outside the west/east containment. The stock menu and
the preceding QA viewers do not gain this stop. Neither PC37, personnel
access, traffic nor any freight workflow is open or certified.

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  --script tests/breakwater_r74_weighbridge_review_gate.gd
qa=tools/breakwater_qa
out="$(mktemp -d)"
godot --headless --path . --disable-render-loop --fixed-fps 60 --script "$qa/export_freight_review_geometry.gd" -- \
  res://examples/breakwater_r74/BreakwaterR74WeighbridgeQA.tscn "$out/actual.ndjson" -215 128 -143 172 8
python "$qa/prepare_weighbridge_offline.py" "$out"
blender -b -t 4 -P "$qa/render_freight_review.py" -- "$out/weigh_approx.ndjson" "$out/weigh_cameras.json" "$out"
python "$qa/label_weighbridge_offline.py" "$out"
```

The last commands create an offline annotated review of actual mesh
geometry. They do not reproduce native shaders, sign text or lighting.

## N02 East closed-road viewer

Open **BreakwaterN02EastReview.tscn**, then pick **N02 East** for the
new 57 m closed segment or **P75 Court** for the previous staff court
and physical closure marker. The new camera reads the native surface mesh
bounds. The fifteen older stations and live menu retain their behavior.

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  --script tests/breakwater_r74_n02_east_review_gate.gd
qa=tools/breakwater_qa
out="$(mktemp -d)"
godot --headless --path . --disable-render-loop --fixed-fps 60 --script "$qa/export_freight_review_geometry.gd" -- \
  res://examples/breakwater_r74/BreakwaterR74N02EastQA.tscn "$out/actual_east.ndjson" -104 105 46 175 8
python "$qa/prepare_n02_east_offline.py" "$out"
blender -b -t 4 -P "$qa/render_freight_review.py" -- "$out/east-offline.ndjson" "$out/east-cameras.json" "$out"
python "$qa/label_n02_east_offline.py" "$out"
```

The exported illustration includes actual mesh placement, not runtime
shader paint, lighting, or sign text. The preview opens no access.

## E02 freight-spine closed viewer

Open **BreakwaterE02Review.tscn** and select **E02** for the two native
carriageway sections, kerbs, footways, and the retained WST15 gap. The
previous sixteen review stops and the live menu are unchanged.

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  --script tests/breakwater_r74_e02_review_gate.gd
qa=tools/breakwater_qa
out="$(mktemp -d)"
godot --headless --path . --disable-render-loop --fixed-fps 60 --script "$qa/export_freight_review_geometry.gd" -- \
  res://examples/breakwater_r74/BreakwaterR74E02QA.tscn "$out/actual_e02.ndjson" -6 4 106 111 8
python "$qa/prepare_e02_offline.py" "$out"
blender -b -t 4 -P "$qa/render_freight_review.py" -- "$out/e02-offline.ndjson" "$out/e02-cameras.json" "$out"
python "$qa/label_e02_offline.py" "$out"
```

Offline illustration preserves placed mesh geometry; it does not represent
runtime lighting, shader paint, textures or Label3D text. Nothing opens a
junction, crossing or traffic/staff/rider access.

## N03 south perimeter / closed viewer

Open **BreakwaterN03Review.tscn** and select **N03** to frame the five
separate perimeter sections. Existing E02, N02, P75 and the other review
stations are retained. Neither gaps, junctions, nor any riding or traffic
access have opened.

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  --script tests/breakwater_r74_n03_review_gate.gd
qa=tools/breakwater_qa
out="$(mktemp -d)"
godot --headless --path . --disable-render-loop --fixed-fps 60 --script "$qa/export_freight_review_geometry.gd" -- \
  res://examples/breakwater_r74/BreakwaterR74N03QA.tscn "$out/actual_n03.ndjson" -370 124 56 352 8
python "$qa/prepare_n03_offline.py" "$out"
blender -b -t 4 -P "$qa/render_freight_review.py" -- "$out/n03-offline.ndjson" "$out/n03-cameras.json" "$out"
python "$qa/label_n03_offline.py" "$out"
```

The illustration preserves actual mesh shapes and context, with simplified
offline lighting and material colors. It omits runtime paint, shaders and
Label3D text and is not a game screenshot.

## N04 basin service crescent

Open **BreakwaterN04Review.tscn** and select **N04** to frame the actual
closed basin road. All 18 earlier stops and live menu navigation remain.
J05 and J08, the Y04 gate, and the Y05 connection remain held; the middle
basin-side maintenance strip is not a through path.

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  --script tests/breakwater_r74_n04_review_gate.gd
qa=tools/breakwater_qa
out="$(mktemp -d)"
godot --headless --path . --disable-render-loop --fixed-fps 60 --script "$qa/export_freight_review_geometry.gd" -- \
  res://examples/breakwater_r74/BreakwaterR74N04QA.tscn "$out/actual_n04.ndjson" -160 125 20 340 8
python "$qa/prepare_n04_offline.py" "$out"
blender -b -t 4 -P "$qa/render_freight_review.py" -- "$out/n04-offline.ndjson" "$out/n04-cameras.json" "$out"
python "$qa/label_n04_offline.py" "$out"
```

Only actual exported native meshes appear in the illustration. Shader paint,
runtime lighting, and Label3D text are not rendered by this offline pass.
