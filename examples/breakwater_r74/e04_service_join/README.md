# E04 service bend: closed road preview

A single continuous 6.00 m carriageway links the previously installed
P71 approach and E04 Upper hard surfaces. It fills the missing surveyed
stations s41.25–76.50 (35.25 m of survey chainage, about 31.0 m along the
refitted centreline). The continuous interval is s15.50–92.75. Neither
P71-D nor the J16 side is opened. The former internal closures are not
through-access portals; the two original physical outer stops remain.

The centreline retains every surveyed vertical level. A blended horizontal
curve between s34 and s84 moves at most 4.46 m from the old baseline.
The adjoining carriageway keeps its existing crowns, kerbs and outer
hard points. The road-edge footway tapers to a kerbed maintenance strip at
the constrained bend and then widens back, without cutting across W6-B18,
K3-04, K3-05 or the B18 access. The narrow maintenance strip is not a
through footway. Existing standalone P71 and Upper previews are unmodified.

```sh
E04_SERVICE_FOOTPRINT=/tmp/e04-native.json \
  godot --headless --path . -s tests/e04_service_join_gate.gd
E02_LOWER_JOIN_FOOTPRINT=/tmp/e02-native.json \
  godot --headless --path . -s tests/e02_lower_join_gate.gd
/usr/bin/python3 tools/breakwater_qa/e04_service_join_footprints.py \
  /tmp/e04-native.json /tmp/e02-native.json
```

Open `EastE04ServiceJoinQA.tscn` explicitly. This source-only review is not
stock-rider or Android approval, and does not change the playable build.
