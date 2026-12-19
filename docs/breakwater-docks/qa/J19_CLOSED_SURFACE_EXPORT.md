# J19 closed grade pad: authoring export

This is an isolated grade-test pad on the plan, not an opened junction. The independently cleared 2 m return and 8 m native-profile blend are unchanged. The export clips each face **1.30 m inside** the original nominal portal so the combined preview cannot overlap retained curved E05 formation. E03 and E05 source scenes and caps remain unchanged; this pad requires its own closures. A future native splice is a separate decision.

- One exact 270.305446 m² formation polygon; 174.276121 m² asphalt and 67.711351 m² footway. Five welded material regions; 8,647 upward-facing Godot triangles. Original analytical (untrimmed) asphalt is 201.576121 m².
- Each arm records 11 native height/signed derivative rays and two inferred road-edge samples at ±3.50 m. The preview_xz field is the offset geometry anchor. Use it for this pad's closures, not the original xz.
- Asphalt maximum triangle grade 2.739547%; contiguous footway maximum triangle grade 4.376868%; kerb top 2.609664%. The toe is a deliberately steep kerb upstand, and the narrow outer feather is a sloping macro join, not a walking/skating surface. No lowered priority-crossing detail is claimed.
- The footway receives a continuous piecewise-planar authoring lattice before triangulation. The first polygon-only variant could produce fake steep derivatives at micron-area corner triangles; the final lattice retains each expected planar gradient when clipped. Region heights agree at coincident XZ vertices.
- The measured existing macro join matches at exterior edge samples outside the three isolated terminal faces; subdivisions follow the retained macro raster edges. The grade pad remains 49.998298 mm away from old E05 formation with zero 2D overlap. Nearest protected path/stunt reserve: K3-10 1.551163 m; W3-09 stays 12.605173 m away.
- A .25 m asphalt scan found zero strict interior low samples. This does **not** prove drainage capacity. Drainage review still needs curb collection, stormwater outfall and actual native roll/contact tests. Do not add decorative grates or relabel the access as open on these numbers alone.

    /usr/bin/python3 tools/breakwater_qa/j19_surface_export.py --verify
    /usr/bin/python3 tools/breakwater_qa/j19_surface_native_interface.py

Run from repository root. Both commands are independent of scene loading.
