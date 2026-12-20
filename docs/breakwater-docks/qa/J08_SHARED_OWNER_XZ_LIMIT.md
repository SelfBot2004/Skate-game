# J08 shared owner with the fixed native cutter

Source e07adcdb9314ca2efa30e6a543cf4e38c9bdd64b. Offline GDAL/OGR
and lossless GEOS WKB constrained triangulation. Union the complete
46-face exported source window, subtract all 14 actual downstream
cutter quads once, and retain the eight literal proven J08 coupons.
No independent per-source clipping, no moved cutter, no aperture
expansion, and no tolerances clearing projected ownership.

The nominal projected partition has zero symmetric difference from
the target. After casting to world float32, its 75 surrounding
triangles still leave 4.897706e-6 m² holes, 1.438527e-5 m² excess,
4.828670e-6 m² overlap with the cutter, and 4.954340e-7 m² overlap
between projected triangles. No degenerate triangles. Also 30
surrounding triangles would cross old source-plane seams (up to eight
faces each); heights were not changed or tested.

This is a representability obstruction, not just a poor triangulator.
Six nonstraight turns in the union boundary correspond to exact,
interior intersections of input edges: three old-only and three
old perimeter versus fixed new cutter. All six intersections have
non-dyadic coordinates. The first new crossing is exactly
(-975775628789/11238703104, 302727259477/936558592), reconstructed
from the raw native face and cut edge endpoints. A finite projected
float32 triangle cover cannot reconstruct a boundary turn at a
non-dyadic intersection of two fixed segments exactly. The display
correlation of rational turns to GEOS uses 1e-9 m solely for reporting;
area acceptance remains exactly zero.

Reproduce using `/usr/bin/python3 tools/breakwater_qa/j08_shared_once.py
docs/breakwater-docks/qa`. It exits zero to report evidence; the
candidate is rejected. To work past this, preserve the accepted
coupons and untouched ownership, explicitly select a shared
representable boundary at affected transitions (which changes the
current derived cutter), then re-evaluate terrain, road and retained
face evidence. Do not silently accept a new cutter, move a survey
register, install a collider, open any cap or add footage.
