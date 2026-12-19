# N12 / Engineering Stores access fit, held
This is a lightweight planning and source-geometry check at s39.50–46.25.
No metres were installed or counted. The candidate exported the native
six-metre carriageway and stock maintenance-edge formation without mounting
the world; a separate projected audit checked the emitted polygons.

The carriageway has no area collision with W6-B08, but touches its edge.
The ordinary formation would overlap W6-B08 by 1.281 m² and the reserved
ACC-B08 entrance by 0.338 m². A normal independent cut is not suitable.
W6-B08's currently modelled concrete ends at x=-114.5; its reserved
continuation is not yet paved. Its line doubles back near the ACC node,
so extrusion from each source segment independently is not safe.

Keep the current N12 closures at s39.34 and s46.41 in place. The
machine-readable plan re-derives all four existing barrier footprints
and their pedestrian and junction clearances from the native cap builder.
It does not claim new barrier ray tests. It also proposes a **pedestrian-only**
2 m interface from the shared W6/ACC node to a matching kerb height.
Its straight centreline grade would be 3.78%; going all the way down to
the asphalt edge over the available run would be 11.38%. Exact crossfall,
mesh seams and floor ownership therefore need a local shared-profile test.
Keep the prior W6 deck intact; any later patch must use one pedestrian
floor owner at the seam, and remove intersecting road feather/macro floors
before adding a deck. Do not install two overlapping top surfaces.

Do not invent a B08 driveway on the personnel route. The parking/service
register calls out the need for a service apron but does not locate the
service door or specify a B08 vehicle corridor. The assigned P73 court is
163.6 m away in the register's straight-line screen; it is not the frontage
shown here. Before a vehicle gate is considered, identify the actual door,
gate route, width and turning need, and address pedestrian priority.
Leave all footpaths, J08 and J09 held until properly connected and tested.

Reproduce from the project root:
```sh
godot --headless --disable-render-loop --path . --script tools/breakwater_qa/export_n12_b08_held_geometry.gd > /tmp/n12-b08-held.log
/usr/bin/python3 tools/breakwater_qa/n12_b08_held_design.py /tmp/n12-b08-held.log --verify
```
