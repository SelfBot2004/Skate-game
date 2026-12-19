# E04 closed P71 approach

This derived East QA scene extends E04Lower back from s20.50 to s15.50: **5.00 m of new hard surface**, **25.75 m of continuous E04**. The 6.00 m carriageway and opposite 1.80 m kerbed footway follow the original alignment and surveyed height. A narrow kerbed shoulder beside P71 widens into the original verge by the previous start. The original far E04 stop and both E01/E02 routes are retained. The physical new terminal stops the road before P71-D and J16, and does not cross either joint. This is not a change to the separate material-only E04 footway review.

```sh
E04_P71_FOOTPRINT=/tmp/e04-p71-native.json \
  godot --headless --path . -s tests/e04_p71_approach_gate.gd
E02_LOWER_JOIN_FOOTPRINT=/tmp/e02-native.json \
  godot --headless --path . -s tests/e02_lower_join_gate.gd
/usr/bin/python3 tools/breakwater_qa/e04_p71_approach_footprints.py /tmp/e04-p71-native.json /tmp/e02-native.json
```

No new through route, driveway opening, junction release, default change, device or stock-rider approval.
