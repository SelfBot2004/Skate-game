# W402 eastern branch: temporary compact fence proof

This is the **shifted east approach**, not the old s7.97 centreline
stop. Six temporary boxes enclose the 3 m drawn arm (u−7.50 to −4.50)
and its widened mouth from s10.75 to 13.75. A separate mouth panel
prevents access to unfinished ground and old pavement. The existing
old s10.22 and s20.53 barriers are not part of this fixture and are
not moved or disabled. Approximate macro heights only set a conservative
vertical test envelope here; no road or terrain collider is present.

Pinned Godot at 60 Hz: 232 capsule checks passed. These include 216 direct
and angled sweeps, 12 diagonal corner sweeps and four negative-control
sweeps that go through when a single barrier is excluded from the query.
All real sweeps must start clear, stop before the endpoint and identify
the intended barrier or its adjacent corner arm. The negative controls
do not remove any objects. The first scratch run included starts already
inside neighbouring fencing; those were replaced with independently
clear positions and tested corners explicitly, without changing the
capsule, margins or result criteria.

OGR on the actual emitted float32 box corners: all six on land, pairwise
overlap at each sealed corner 0.032394–0.032403 m², zero old W402 envelope
overlap (nearest 0.214 mm at the temporary mouth stop). All 1,128 other
mapped guards clear; nearest 3.741694 m. This is not evidence of mounting,
ground support, stock rider traversal or any opening. The mouth barrier
and actual original caps must stay installed until a separate held test
proves a real side weld and continuity, with a verified fallback.

```sh
/usr/bin/python3 tools/breakwater_qa/w402_east_guard_plan.py >/tmp/w402-east-guard-plan.json
W402_EAST_GUARD_PLAN=/tmp/w402-east-guard-plan.json godot --headless --path . \
  --disable-render-loop --fixed-fps 60 -s tests/w402_east_guard_compact.gd |
  sed -n 's/^W402_EAST_GUARD //p' >/tmp/w402-east-guard-native.json
/usr/bin/python3 tools/breakwater_qa/w402_east_guard_plan.py --audit /tmp/w402-east-guard-native.json
```
