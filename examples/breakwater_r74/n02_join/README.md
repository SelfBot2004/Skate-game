# Closed N02 dock lamp splice
Open `N02LampJoinQA.tscn` from the repository in Godot. The two previously
independent eastern hard sections now form one 82 m closed preview
(s263–345). Exactly 8 m of hard 7.3 m asphalt is new (s280–288).
The existing approach crowns are continuous across the joined boundary; the
two inward feathers and their temporary internal guards are replaced only
here. Four original outer panels still close their respective intervals.
J05, J07, P75-D and all crossing reservations remain closed.

The lamp-side maintenance apron narrows locally, not the carriageway or
the opposite 1.8 m footway. The lamp reservation remains clear by 0.462 m
and does not gain a lamp installation. This is not a second continuous
walking route. Existing east lamp and utility casting art still loads.

Native scene comparison passed 3,847 assertions; all 948 join columns
found exactly one named pavement owner. Max measured error from analytic
grade was 0.962 mm. At 238 outside witness columns all floor owners were
retained with at most 0.003 mm height drift. 40 directional ray strikes
verified the four retained physical panels. GIS used exact emitted cut
rings against 850 plan items and reserves. This does not waive stock-rider,
turning, real drainage, or production build checks.

```sh
godot --headless --editor --import --path . --quit
N02_JOIN_RINGS=/tmp/n02-join-rings.json godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/n02_lamp_join_gate.gd
/usr/bin/python3 tools/breakwater_qa/n02_lamp_join_footprint.py /tmp/n02-join-rings.json docs/breakwater-docks/R7.1
```
