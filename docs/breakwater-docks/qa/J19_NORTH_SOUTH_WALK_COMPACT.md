# J19: North and south walking seams

The compact fixture uses the existing E03 West and E03 Mid source
builders and the exact J19 three-arm pad exporter. It does not run
the whole map, mount macro terrain, open a guard or modify any existing
component. A second, opt-in --full mode uses the same pedestrian checks
in the unchanged held host and also verifies the three original outer
barriers. Compact evidence is not a full-mode pass.

All 3,388 compact checks passed. Each of four source footway halves
at the north and south seams has 231 sole-owner floor rays, 105
standing-capsule checks and six bidirectional chest-height clearance
rays. The sampled depth is 3.50 m through each seam; these are not
new or credited walking metres. The worst height difference over
the 16 mm seam bracket is 0.028611 mm. Sampled longitudinal grade is
at most 1.218%, crossfall at most 1.642%. All ordinary kerbs stayed
118.595–119.664 mm, so these footways do not imply a designated crossing
or dropped kerb. No Android, walking controller, or playable routing
approval follows.

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/j19_north_south_walk_gate.gd |
  sed -n 's/^J19_NS_WALK //p' | /usr/bin/python3 -m json.tool --sort-keys |
  cmp - docs/breakwater-docks/qa/j19-north-south-walk-compact.json
# Append -- --full to the Godot command for the separate full-host check.
```
