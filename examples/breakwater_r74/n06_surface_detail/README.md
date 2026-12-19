# N06 compact warehouse service road: localized surface details

Open `BreakwaterN06SurfaceDetailQA.tscn` directly. The source mounts the
existing two opt-in N06 reprofiled road pieces. Three 0.10m-wide R7.2
diagram-1008 marks at s154–156, 160–162 and 172–174 use the **actual**
existing −0.75m shifted native carriageway crown, not the nominal plan axis.
There is no paint in the retained gap beside the lamp.

Two irregular rolled-asphalt repairs and one branching crack-seal run tell
the maintenance story without repeating dressing up the whole road. Each
uses only the established asphalt carriageway in the native preview. The
dark border gives a separate seal finish and the inner material has fine
world-space aggregate, with no repeated atlas tile. The existing skateboard
collision surface remains intact and smooth underneath. Both end caps and
the two parallel skate routes remain untouched. Do not regard the narrow
service edging as an accessible footway or a dropped kerb.

The preview creates no additional road, footway, route approval, Android
build, traffic control, or stock rider/performance claim. Reproduce after
editor import from repository root:

```sh
/usr/bin/python3 tools/breakwater_qa/n06_surface_detail_plan.py --verify
godot --headless --path . --script tests/n06_surface_detail_kernel.gd
godot --headless --path . --script tests/n06_surface_detail_gate.gd
```
