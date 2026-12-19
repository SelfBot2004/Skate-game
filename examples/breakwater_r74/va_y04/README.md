# VA-Y04 held external workshop approach
Extends the isolated Y04 closed workshop fixture, without repositioning or
opening its gate, and without adding the fixture to the game map selector.

The R7.3 VA-Y04 connector and R7.4 companion grade schedule define a 6 m
approach from the N04 centerline toward (−89, 215). This pass models its
last 8.648 m of centerline (51.887 m²), from the yard frontage to a
conservative cap 5.75 m from the N04 centerline. That leaves 2.25 m
between the cap and the indicative 7 m N04 carriageway edge. The reserve
is a hold for possible unbuilt verge/footway and final tie-in, not an
approved pavement width or reserved stop line. No kerb opening, traffic,
skip service or public access is built.

The new surface uses the exact original macro triangles clipped once from
the source, under the same terrain owner as the workshop. The existing
joint at X=−89 remains flush. There is no overlay collider, new route
label, or translation of the workshop. Existing CC0 ambientCG Asphalt033
albedo (art/bd04/asphalt033/SOURCE.md) is reused. The asphalt is distinct
from the concrete hardstand; protect the plain apron from extra props.
WST05 remains its own held compound rather than using this approach.

## Checks
- 2,643/2,643 desktop Godot assertions: one collider over the dense new
  strip, original N04 terrain uncut in the tested reserve, 0.027 mm
  worst sampled seam error, and maximum native grade error 0.0042 mm.
- The inherited actual locked leaf still blocks a normal-layer vehicle
  box even though all three short pre-gate sweep paths have clearance.
  No live traffic steering, HGV swept-path check or phone benchmark.
- Closed standalone scene loaded with named review camera. The headless
  checks do not establish in-game rendered quality.
- Separate surveyed XZ footprint leaves at least 7.103 m to WST05,
  7.919 m to B07, 25.937 m to a mapped skate route, and 18.475 m to
  the closest R7.4 ground stunt footprint.

## Use
In an already imported private checkpoint with y04_closed present, copy
Y04ClosedServiceApproach.tscn, VA_Y04.json, va_y04_ground.gd and va_y04_gate.gd
together into examples/breakwater_r74/va_y04. Run:

    godot --headless --path . --quit-after 6 res://examples/breakwater_r74/va_y04/Y04ClosedServiceApproach.tscn
    godot --headless --path . --script res://examples/breakwater_r74/va_y04/va_y04_gate.gd

Plan generation: approach_plan.py <R7.1 plan directory> --output VA_Y04.json.
Evidence: plan.log, qa.log, open.log. Scene replaces the inherited terrain
script; never instance both whole fixtures together. Preserve the original
map, Y04 gate closure and N04/footway holds until assessed separately for
site priorities, drainage, clearances, service and actual ride interactions.
