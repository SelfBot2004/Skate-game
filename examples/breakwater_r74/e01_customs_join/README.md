# Closed E01 customs road join

This separately opened fixture fills **6.00 m** of previously missing E01
between s140.25 and s146.25. It joins the former separate E01Middle and
EastExtraE01Verge pieces into **54.75 m** of continuous pavement
(s96.50–151.25). Rebuilt old pavement is not counted as new mileage.
Only the two obsolete interior QA road panels are absent; the outer
panels remain at the original hard ends. Existing playable and source
preview scenes are not changed.

The link retains all 7.30 m of surveyed asphalt and the 1.8 m opposite
footway. The narrower frontage edge tapers gradually to a short sealed
ground tie so the ACC-B17 and W6-B17 reserves stay intact. A smooth local
horizontal adjustment is at most 0.16 m; the adjusted road goes back
to the prior centreline and direction before rejoining both prior pieces.
No path crosses the carriageway here. No junction, signed traffic,
drainage or stock-rider approval is inferred from the geometry.

The first survey-based alternative with a rapid lateral easing was
rejected for a folded outer section. The accepted design translates original surveyed cross-sections with a rounded
lateral envelope that preserves a continuous, non-inverting ribbon.

Open `res://examples/breakwater_r74/e01_customs_join/E01CustomsJoinQA.tscn`.
From Godot project root:

```sh
godot --headless --editor --import
E01_CUSTOMS_FOOTPRINT=/tmp/e01-customs-join.json \
  godot --headless -s tests/e01_customs_join_gate.gd
E01_CUSTOMS_BASELINE=/tmp/e01-customs-baseline.json \
  godot --headless -s tests/e01_customs_baseline_cap_gate.gd
/usr/bin/python3 tools/breakwater_qa/e01_customs_join_footprints.py \
  /tmp/e01-customs-join.json /tmp/e01-customs-baseline.json
```
