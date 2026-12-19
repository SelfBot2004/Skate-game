# Independent N04 full-width closed road pieces

Open `DistrictExtraClosedRoadsQA.tscn` explicitly. The inherited
N05 welfare, N06 compact service runs and all existing holds remain in
place. This fixture adds one isolated road preview: N04 s113.00–122.00,
with 9.00 m of full 7.00 m asphalt. There is no connection to the old pieces.
The proposed N04 s28.50–32.50 cut is excluded from this fixture and ledger claim.

The +2.15 m surveyed lateral fit preserves the Y05 yard and crossing
reserves. The compact cross-section uses modeled kerbs, aprons and side
feathering, not footways or permission to create a crossing. The 1.25 m end
feathers are terrain transitions, excluded from the hard-pavement measure.

The 4 m N05 candidate s141.50–145.50 **did not pass the native cut
preflight** and is not included, despite a positive GIS clearance
screen. W6-B03 remains unchanged. The long missing N06 segment
s28–61.497 did not fit a real full-width compact cross section
outside the parallel K3-12/K3-13 and nearby crossing reserves;
no new N06 metres or protected paths were moved to make it fit.

No default scene, release APK, live traffic route, stock-rider pass,
crossing or jurisdictional approval is implied.

```sh
godot --headless --path . -s tests/district_extra_road_cuts.gd > /tmp/district-cuts.log
godot --headless --path . -s tests/district_extra_roads_gate.gd > /tmp/district-native.log
/usr/bin/python3 tools/breakwater_qa/district_extra_roads_plan.py --cuts /tmp/district-cuts.log --caps /tmp/district-native.log
```
