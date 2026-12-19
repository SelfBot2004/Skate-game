# E01 customs-to-quay closure preview

This is a separate closed Godot fixture, not a change to the playable map. It tests joining the E01 Customs span (s96.50–151.25) and E01 East (s154.25–170.25) with **3.00 m** new asphalt. The preview target is **73.75 m** continuous hard surface, not 73.75 m new. Original survey centre, far ends, and full **7.30 m** carriageway remain; the kerbed positive-side **1.80 m** footway is continuous. The negative roadside widens from the existing maintenance shoulder to the old East footway. Only the outside positive-side feather is narrowed beside the RT04 reserve; no crossing or junction is opened.

The one terrain owner replaces the two inward feathers before cutting the substrate; the two inside construction barriers are omitted in this scene only, and the comparison gate checks the two original far panels byte for byte. This is not a stock-rider, Android or default-build test.

```sh
export E01_QUAY_BASELINE=/tmp/e01-quay-baseline.json
E01_QUAY_BASELINE_ONLY=1 godot --headless --path . -s tests/e01_quay_join_gate.gd
E01_QUAY_FOOTPRINT=/tmp/e01-quay-footprint.json \
  godot --headless --path . -s tests/e01_quay_join_gate.gd
godot --headless --path . -s tests/e01_quay_full_span.gd
godot --headless --path . -s tests/e01_quay_outer_caps.gd
E01_CUSTOMS_BASELINE=/tmp/e01-baseline-footways.json \
  godot --headless --path . -s tests/e01_customs_baseline_cap_gate.gd
/usr/bin/python3 tools/breakwater_qa/e01_quay_join_footprints.py \
  /tmp/e01-quay-footprint.json /tmp/e01-baseline-footways.json
```
