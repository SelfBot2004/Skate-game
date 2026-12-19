# E06 P72 held shared grade

This standalone opt-in fixture models the shared threshold where the P72-D staff driveway meets E06. The stock kerbed profile would step across the driveway. An inset, flush asphalt apron gradually removes that step over the mapped mouth; it ends **25 mm short of the original P72 parking footprint**, at its unchanged ground height. The drive approach behind the gate remains supported. A separate **physical driveway-mouth panel** still prevents public passage into the parking, in addition to the original lower E06 stop and new far E06 stop before J21. No driveway or crossing is opened by default.

| Portion | Change |
|---|---|
| E06 s9.75–55.75 | 46.00 m of joined pavement geometry in this one closed fixture |
| s45.50–47.00 and s53.00–55.75 | 4.25 m ordinary newly formed road outside the intentionally shared hold band, subject to exact clearance |
| s47.00–53.00 | 6.00 m **protected shared-grade evidence only**, not ordinary new road mileage or a driveway opening |

The signed parking outline, bays, west access and J20/J21 holds are not redefined. An overlap with the original P72-D approach is intentional **only within the named shared band**; any parking intersection, outside-band approach overlap, or ordinary reserve shortfall fails the separate footprint check.

```sh
E06_P72_SHARED_FOOTPRINT=/tmp/e06-p72-shared-native.json \
  godot --headless --path . -s tests/e06_p72_shared_grade_gate.gd
/usr/bin/python3 tools/breakwater_qa/e06_p72_shared_grade_footprints.py /tmp/e06-p72-shared-native.json
```

This is map source geometry, closure and contact verification only, not approval to open the staff driveway, change default gameplay, release a phone build or promise strict stock-rider traversal.
