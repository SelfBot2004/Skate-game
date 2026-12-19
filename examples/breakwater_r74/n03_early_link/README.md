# N03 early link (closed preview)

Combines the existing s31–39 north pilot and s41.5–107 arm in an
independent 76 m closed fixture. Only s39–41.5 (2.5 m) is new on the
road ledger. The early segment uses the full registered 7.3 m
carriageway and two footways under one terrain owner; it does not
add a traffic or pedestrian crossing. The previous interior stops
are absent, but the s31 and s107 starts/ends remain closed, the
other four arms are unmodified, and the full upstream PC11 buffer
is protected. The s31 closure is the standard N03 panel design at
the same historical hard terminal rather than the pilot's independent
closure model.

    N03_EARLY_LINK_FOOTPRINT=/tmp/n03-early-link.json godot --headless --disable-render-loop --fixed-fps 60 --path . --script res://tests/n03_early_link_gate.gd
    /usr/bin/python3 tools/breakwater_qa/n03_early_link_footprint.py /tmp/n03-early-link.json

No gameplay, device, traffic or release approval is implied.
