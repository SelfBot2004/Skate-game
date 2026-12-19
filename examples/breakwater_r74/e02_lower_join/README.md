# East closed road links

This candidate inherits the E01 Customs-to-Quay preview unchanged, keeping its 73.75 m native route. It builds **5.25 m new** E02 pavement between s17.00 and s22.25, replacing only the neighbouring inward feathers. E02 is one **21.00 m** continuous closed native road from s10.00 to s31.00, with its original 7.30 m carriageway, 1.80 m kerbed footway and maintenance shoulder. The existing far barriers remain at their exact locations.

The unchanged s20 plan bend was too sharp for the full-width cross section. A local endpoint-tangent-matched alignment smooths the missing 5.25 m, with surveyed heights and the existing spans outside the new piece kept unchanged, including the narrowly resampled prior s30.50 E02Upper seam. No held junction or crossing is opened. This is not a playable, traffic, rider or Android approval.

```sh
E02_LOWER_JOIN_FOOTPRINT=/tmp/e02-lower-emitted.json \
    godot --headless --path . -s tests/e02_lower_join_gate.gd
/usr/bin/python3 tools/breakwater_qa/e02_lower_join_footprints.py /tmp/e02-lower-emitted.json
```
