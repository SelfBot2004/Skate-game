# B14 approach furniture, held preview

Open `res://examples/breakwater_r74/w6_b14_frontage/B14FrontageQA.tscn`.
The existing 17.023 m W6-B14 test footway still does not lead to the B14
threshold or provide a PC49 crossing. Original road geometry and all 80
physical road caps remain unchanged. This is not a playable world or APK.

A bench at XZ (-141.8, 240.5), lidded bin (-141.8, 243.0), and authored
freight-office identifier board (-141.8, 245.5) face west toward the existing
test strip; none sits on its clear 2 m walk. The board identifies B14 and W6,
without an arrow or promise of access. Each mount requires nine witnesses of
existing macro ground before any prop is added. Simple static boxes and a
cylinder provide obstacle collision, not grind surfaces.

- Seat: existing [Stuart Attenborrow model](../../../art/bd04/premade_shared/modular-street-seat-lod.ASSET_SOURCE.json), CC0-1.0.
- Bin: existing [GurJas Studios model](../../../art/bd04/roadside/service_verges/CREDITS.md), CC0-1.0.
- Notice board: original project geometry and text; no downloaded asset.

```sh
godot --headless --editor --import
godot --headless --disable-render-loop --fixed-fps 60 \
  -s tests/w6_b14_frontage_gate.gd >/tmp/b14-frontage.log
/usr/bin/python3 tools/breakwater_qa/w6_b14_frontage_layout.py /tmp/b14-frontage.log
```

Geometry checks preserve the original deck, kerbs and PC49 ray behavior and
screen conservative prop bounds against mapped route reservations. They are not
stock rider, rendered-pixel or Android performance approval.
