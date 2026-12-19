# B10 and Y08: closed weighbridge frontage
Open `review/BreakwaterWeighbridgeReview.tscn` for the optional tenth prior
road stop plus eleventh office/yard camera, or load `BreakwaterR74WeighbridgeQA.tscn`
for the local scene. Neither is an entry in the live map picker.

The supplied R7.1 masterplan, levels and parking register match the committed
inputs semantically. The R7.2 PC37 hold and the R7.3 requirement for proven
freight access, separate approach/exit and bypass control this phase.
- B10 retains its exact 17 × 12 m building footprint and existing east door at
  X=-185, Z=157. The locked entry now has a raised 1.5 × 1.8 m landing at
  +0.874 m and a flush original enamel isolation notice. The walls have a
  weathered brick material and a representation of the closed transaction
  panel, not a working window, staffed counter or new access.
- Y08 is the exact 23 × 11 m surveyed yard. The flush 18 × 3 m deck is an
  inactive sample. One shared terrain owner cuts and fits hardstand/deck
  surfaces at original grade, after validating the planned geometry.
- Four physical boundaries protect the yard and preserve the adjacent
  ACC-B10 staff reservation. A supplied Pack 11 CC0 mast sits outside the
  measured straight-lane envelope with all lamps dark. See
  `weigh_art/README.md` for exact asset identity and alternatives held back.
- No actual weighing, turning/bypass, driver wayfinding, parking connection,
  new skatable transition, traffic, crossing, or accessible ramp is implied.
  B10's raised threshold, N02 and PC37 remain held. No full map, Android or
  in-game graphics verification is claimed.

Repro from the verified project root (Godot 4.8):
```sh
godot --headless --editor --import --path . --quit
godot --headless --disable-render-loop --fixed-fps 60 --script tests/breakwater_r74_weigh_static_gate.gd -- res://examples/breakwater_r74/BreakwaterR74WeighbridgeQA.tscn /tmp/skatelab-weigh-faces.json
/usr/bin/python3 tools/breakwater_qa/audit_weighbridge_footprint.py docs/breakwater-docks/R7.1 /tmp/skatelab-weigh-faces.json
godot --headless --disable-render-loop --fixed-fps 60 --script tests/breakwater_r74_y08_holds_gate.gd
godot --headless --disable-render-loop --fixed-fps 60 --script tests/breakwater_r74_weighbridge_review_gate.gd
```

The standalone N02 static baseline remains 23,129 checked assertions. Applying
its old *outside N02 must be old macro terrain* invariant to the expanded
scene intentionally finds eight design changes inside the new B10/Y08 works;
these are not N02 changes. The complete B10/Y08 A/B gate explicitly defines
the new area and independently retests the N02, older district and new floors.
Its exported N02 collision mesh still matches the exact CP15 export.
