# N01 north continuation with a fixed lamp

This opt-in native QA scene keeps the N01 four-section road from
s80.50 to s192.50 and connects the separately built approach from
s195.50 to s211.00. Exactly **3.00 m** of surveyed asphalt is new,
yielding **130.50 m** inside the closed preview. The existing full
7.30 m carriageway, crown and the negative-offset raised footway
are retained through the join.

The positive side changes to the maintenance cross-section of the old
north approach; it is not an asserted new pedestrian connection.
L-N01-07 stays outside the native tapered formation and is not moved
or installed by this fixture. The screen remains at each original
outer terminal and outside crossing/junction reservations remain
unchanged. No rider, Android or normal game approval is implied.

```sh
N01_NORTH_EXACT=/tmp/n01-north-exact.json \
  godot --headless --disable-render-loop --fixed-fps 60 --script tests/n01_north_join_gate.gd
/usr/bin/python3 tools/breakwater_qa/n01_north_join_footprint.py /tmp/n01-north-exact.json
```
