# N07 surveyed terminal fit (closed opt-in)
Retains the accepted B05 link, full six-metre carriageway and existing
footway/maintenance cross sections. Advances only its two physical terminal
stops: **0.50 m** toward PC07 (s15.75–16.25) and **0.49 m** toward the final
survey limit (s101.50–101.99). Both closures remain in place; J14, PC07,
B05 access and all pedestrian reservations remain held. No default scene,
gameplay or stock rider acceptance changes.

Run from the project root:
```sh
export N07_TIPS_REPORT=/tmp/n07-tips-native.json
godot --headless --disable-render-loop --path . --script tests/n07_endcaps_native.gd
/usr/bin/python3 tools/breakwater_qa/n07_endcaps_footprints.py "$N07_TIPS_REPORT" --verify
```
