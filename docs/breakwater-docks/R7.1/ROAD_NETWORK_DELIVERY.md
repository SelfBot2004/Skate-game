# Breakwater road programme
Scope: all 22 roads in the R7.2 traffic register (3,833.007 m of survey
centreline), 25 planned junctions, 52 physical crossing reservations,
six terminal turning reservations and four revised service-apron links.
These are planned controls, not opened or certified facilities. Track
verified road geometry as intervals rather than claiming a road is
complete whenever one piece of it exists.

## What must be resolved
1. **Southern perimeter and basin spine:** N03 and N04 carry the perimeter
   sweep and basin access. Reserve the junction tie-ins and test clearance
   around the workshop, courts and south-side routes. N04/Y05 needs a
   purpose-designed cut boundary and turning envelope; do not trim a
   right-of-way or yard by eye. Preserve J04/J08/J09/J10 and N03's saved
   crossing approaches until individual treatment.
2. **Western freight system:** N01, R401 and their service roads form the
   other main freight approach. Define the J01 throat (the register states
   a 3.95 m source alignment gap) and the other main tie-ins before cutting.
   R402/Y42 and R405/Y44 are nominal envelope conflicts for actual fit
   review, not active access.
3. **Eastern freight system:** finish the N02 and E02 gaps, then resolve
   the E01, E02, E03 and E05 junctions J07/J16/J17/J18 with a *single*
   graded junction owner. Resolve WST15 and E02 crossing approaches in
   isolation, then test occupied paths inside the proposed compound.
4. **Local and dedicated access:** stage and validate remaining service
   aisles, parking courts, yard-only driveways, walking connections and
   terminal turns. N10/P01 and N11/P02 conflict at the schematic screen;
   reserve vehicle manoeuvring and never imply an accessibility approval.
5. **Connection and release checks:** for each junction separately model
   tapers/kerbs, pavement and swept envelopes; validate route gradients,
   access priority, sightlines and barriers. Re-run native wheel contact
   and real stopping through the connected test scene, retain all adjacent
   older surfaces, and get the appropriate opening decision. Handle
   desired visual detail without inventing working drainage or
   adding a collider over a road.

The conservative OGR whole-map screen flags source overlaps for
engineering review; examples above are not proven runtime geometry
defects or real road standards. Many road-to-road overlaps are intended
junctions. Closed road meshes do not form a valid through route simply
because their diagram endpoints nearly meet.

## Repeatable ledger
```sh
python tools/breakwater_qa/road_network_ledger.py docs/breakwater-docks/R7.1 docs/breakwater-docks/R7.1/R74_Road_Staging_Public_Handoff.json /tmp/breakwater-network.json
python tools/breakwater_qa/render_road_network_ledger.py /tmp/breakwater-network.json /tmp/breakwater-network.png
/usr/bin/python3 tools/breakwater_qa/road_risk_screen.py docs/breakwater-docks/R7.1 >/tmp/breakwater-road-risks.json
```
Use declared native evidence before adding a stage to the input. The ledger
rejects overlaps between recorded intervals to avoid double-counting.
It does not count taper caps, playability or legacy prototype roads.
