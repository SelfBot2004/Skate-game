# N01 north closed preview: markings and cast-iron surface detail

Open `BreakwaterN01NorthDetailsQA.tscn` directly. This opts into the
existing capped N01 NorthClosed formation at s167.75–192.50 with both
existing 1.80m walks. It does not change the startup scene or road
geometry. Three complete registered R7.2 diagram 1008 dashes follow
the smoothed center and stay well inside the caps. The registered
dash straddling the inner cap clearance is not painted.

Two hand-placed staggered slotted cast-iron gully faces sit near opposing
kerbs, and a round diamond-tread inspection lid completes the ordinary
street utility details. All sit visually flush over the established asphalt.
No open holes or new colliders are added. The surveyed road is nearly flat
in this reach, so the decorative grille geometry is not evidence of flow,
capacity, engineering approval or live drainage.

The hold bodies, lamps and both pavement corridors remain untouched.
No new road or footway metres, operational traffic, stock rider approval
or Android package. From repository root after importing assets:

```sh
/usr/bin/python3 tools/breakwater_qa/n01_north_details_plan.py --verify
godot --headless --path . --script tests/n01_north_details_kernel.gd
godot --headless --path . --script tests/n01_north_details_gate.gd
```
