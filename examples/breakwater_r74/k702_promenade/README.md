# K7-02 southwest shore promenade — held native preview

K702PromenadeQA adds one continuous 60.00 m section of the public-plan southwest promenade on surveyed s164.00–224.00. It is 3.50 m clear between modelled 125 mm kerbs, with scanned concrete, 85 mm raised centre grade, 1.2% crossfall and one gentle existing survey bend. One macro terrain owner, and real cut, deck and edge collision. Neither the default game nor the existing western test scene, roads, staff access or skate routes are changed.

The two work screens enclose the run; no transition through the public route endpoints or crossings is approved. The section follows the land shore, not the seawall over water, with about six metres clear to the source coastline. All road, stunt, access and other closed footway geometries remain separate. The approach does not reuse K7-01, K7-04 or W3-07 pavement. An isolated micro-sector check verifies all paving witnesses with the 85 mm internal division phase before the complete optional scene runs the real full-width, kerb, native seam, prior road and cap tests.

    K702_WALK_FOOTPRINT=/tmp/k702-walk.json godot --headless --path . --script tests/k702_promenade_gate.gd
    /usr/bin/python3 tools/breakwater_qa/k702_promenade_footprint.py /tmp/k702-walk.json --verify
