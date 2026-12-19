# N04 basin service road: staged approach and tie-in design screen
Open the closed N04 review in Godot. The previous roads and live map
picker remain unchanged. The road is modelled first, not opened.

Four nominal surveyed N04 sections (7.0 m running width) are s17–26,
s35–65, s76–110 and s139–165, 99 m total. Both end sections retain
full footways. Through the middle, the west footway is retained but
the east kerb is followed by a narrow, non-through service edge rather
than a false pedestrian link across Y05. Formation is surveyed and
original excluded land remains excluded. No accessible-route or
drainage claim. VA-Y04 and both junctions remain physically held, as do
PC20, PC30, PC26 and the Y05 promenade.

## How it ties into the surveyed layout
- **J05 (N02 × N04):** datum match within roughly 1.3 mm using the
  sampled profiles. PC20 and PC30 are only 2.362 m apart. Design a
  coordinated protected crossing and preserve the two access routes;
  do not place independently duplicated drops or merge them by eye.
- **J08 (N03 × N04 × N12):** nominal source grade heights around
  0.132 m agree to less than 1 mm. The sampled N03 profile comes within
  0.302 m horizontally of the planning anchor; this is a screening
  result, not a surveyed pavement joint. West N03 and the N12 spur
  arrive only 19.586° apart. They need a single compound geometry
  and an actual vehicle sweep, rather than two overlapping T-junctions.
  The two N03 approaches and a short N04 end are left unjoined.

Generate the engineering sketch from original files:
```sh
python tools/breakwater_qa/basin_junction_screen.py docs/breakwater-docks/R7.1 /tmp/basin-fit.json
python tools/breakwater_qa/render_basin_junction_screen.py docs/breakwater-docks/R7.1 /tmp/basin-fit.json /tmp/basin-fit.png
```
The separate plan is a design screen, not an in-game screenshot, live
route, swept-path approval, or claim of compliance.
