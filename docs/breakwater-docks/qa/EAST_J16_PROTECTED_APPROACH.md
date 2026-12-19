# J16 held approaches: independent native rehearsal check

J16 remains a planned E01 / E02 / E04 junction, not a route between the
two independent test parcels. This check queries the actual inherited
E01 east barrier and E02 start barrier at three heights, nine markers
across each full span and in both directions. It also samples the
nominal J16 8 m disk on a 0.5 m lattice while probing two positive
carriageway controls outside the hold.

The straight chord between the two actual closure centers is a
negative routing control. Even if an overview makes the gap look
short, this is not a path and the chord must not be followed.

Run from the repository root:

    godot --headless --path . --script res://tests/east_j16_protection_gate.gd
    /usr/bin/python3 tools/breakwater_qa/east_j16_panel_distance.py docs/breakwater-docks/qa/east-j16-protection-native.json

No fixture, default, geometry or player controls are edited. This is
a physically sampled hold inventory, not proof of pedestrian exclusion
over raw terrain or an elapsed playtest.
