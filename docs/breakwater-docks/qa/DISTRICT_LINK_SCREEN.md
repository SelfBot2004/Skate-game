# N02–N05 road-link feasibility batch

All existing sections and caps stay in place; nothing is opened.

- **N02 136–220 and 239–263:** intersect registered holds; not routine infill.
- **N02 280–288:** the normal footprint hits L-N02-10. A lamp-side apron has a viable **plan-only** footprint in the 5.50 m of ground between the two existing macro cut feathers. Exact runtime border vertices form two 12.520 m shared edges, with zero overlap of either old surface, 0.463 m reserve clearance around the lamp, and 1.319 m minimum distance to the six native caps. The opposite footway stays full width. The lamp-side edge is a maintenance apron, not a wheelchair route. A straight, crowned road would miss the native tie-in heights by up to 99.870 mm. A usable 8 m hard-surface splice would need a common terrain owner and replacements for both inside feathers and caps, then actual geometry and stock-rider proof.
- **N03:** each of the five gaps between staged sections overlaps a named register hold.
- **N04 26–35:** Y05 is only 0.114 m off the asphalt and intersects the proposed kerb and standard formation.
- **N04 65–76:** existing asymmetric shoulder clears the lamp but the official six-metre VA-Y04 workshop-access reservation cuts directly across the road. Plan intersection is 35.201 m² of the carriageway and 37.661 m² of the asymmetric formation. The unchanged Godot cutter refuses to install a joined 35–110 proposal. This needs a junction/yard-threshold design, not an infill strip.
- **N04 110–139:** intersects registered hold at s129.77–133.77.
- **N05:** only one staged span; there is no pair to connect.

The [district plan evidence](district-link-screen.json) covers all inter-span gaps
on these four surveyed routes. [N02 portal evidence](n02-lamp-portal-screen.json)
uses 144 read-only physics ray columns and actual collision boundary footprints.

Reproduce from repository root after importing Godot assets:

```sh
/usr/bin/python3 tools/breakwater_qa/district_link_screen.py
godot --headless --disable-render-loop --fixed-fps 60 --path . \
    -s tests/n02_lamp_portal_probe.gd >/tmp/n02-lamp-portals.log
/usr/bin/python3 tools/breakwater_qa/n02_lamp_portals.py /tmp/n02-lamp-portals.log
godot --headless --path . -s tests/n04_middle_join_decline.gd
```
