# B11/B12 marine utility facade dressing

Instance MarineUtilityFacadeDressing.tscn at identity as a QA child of
BreakwaterR74PremadePass2QA. It styles the actual Power and Pump House B11
and Marine Stores B12 façades facing the restricted Y06 marine utility
apron:

- Three exterior condensers serve segregated plant and stores work areas.
- Four wall floodlights point toward the service apron without installing
  active lights, trigger nodes or shadow work at runtime.
- Three wall security lamps mark two retained restricted staff doors and
  a rear service corner.

Ten prefab meshes use three Pack 06 assets. The shared wall-flood asset is
credited in art/bd04/premade_shared/Pack06WallFlood-CREDITS.md; the shared
aircon and security light retain the provenance of their originating lanes.
No floor props, roof changes, materials on the original architecture,
entry changes or new collision. The two lamps above door openings
are intentionally high enough to clear those corridors while leaving both
closed doors and approaches untouched.

Run after standard asset import:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/marine_utility_facade_gate.gd >/tmp/marine-facades.log
/usr/bin/python3 tools/breakwater_qa/marine_utility_facade_audit.py /tmp/marine-facades.log
```
