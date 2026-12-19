# E03 W6-B21 bypass preview

Standalone closed E03 candidate. It joins the staged E03 J17 approach at s223.25 and outer corridor at s234.25 using **11.00 m** of newly continuous hard pavement. Overall E03 in this fixture is **54.75 m** from s198.75–253.50. The border crossings, junctions and W6-B21 walkway remain closed and unmodified. Not mounted in the East E01/E02 fixture or the playable build.

Keeping the surveyed centre without alterations puts existing W6-B21 inside the carriageway; rotating a sharp gap-only correction also failed feasibility. A 1.30 m maximum lateral correction extends through the neighbouring pavement inside the far caps (s218.50–244.25), retains the 7.0 m carriageway and the original longitudinal surveyed grade, with a shorter verge beside the constraint. The alternate sidewalk portions belong to their previous road shapes; no pedestrian crossing is indicated, opened or claimed. The original far road caps continue to bound the route.

```sh
E03_W6_JOIN_FOOTPRINT=/tmp/e03-w6-native.json \
  godot --headless --path . -s tests/e03_w6_join_gate.gd
/usr/bin/python3 tools/breakwater_qa/e03_w6_join_footprints.py /tmp/e03-w6-native.json
```
