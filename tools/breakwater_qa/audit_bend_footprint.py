#!/usr/bin/python3
"""Project actual Godot floor triangles into surveyed clearance geometry."""
import argparse
import json
from pathlib import Path
from osgeo import ogr

parser = argparse.ArgumentParser()
parser.add_argument("source_project", type=Path)
parser.add_argument("native_faces", type=Path)
args = parser.parse_args()
folder = args.source_project / "docs/breakwater-docks/R7.1"
read = lambda name: json.loads((folder / (name + ".json")).read_text())
plan = read("Breakwater_Docks_Masterplan_R7_1")
r3 = read("R7_3_Whole_Map_Corrections")
r4 = read("R7_4_Integration_and_Stunt_Register")

def polygon(points):
    ring = ogr.Geometry(ogr.wkbLinearRing)
    for x,z in points: ring.AddPoint_2D(x,z)
    ring.CloseRings()
    poly = ogr.Geometry(ogr.wkbPolygon)
    poly.AddGeometry(ring)
    return poly

def road(r):
    line = ogr.Geometry(ogr.wkbLineString)
    for p in r["points"]: line.AddPoint_2D(*p)
    return line.Buffer(r["width"]*.5,24)

def rect(r):
    l,b,r,t = r["bounds"]
    return polygon([(l,b),(r,b),(r,t),(l,t)])

def footprint(floors):
    poly = ogr.Geometry(ogr.wkbMultiPolygon)
    area = 0.0
    for i in range(0,len(floors),3):
        tri = polygon([(x,z) for x,_,z in floors[i:i+3]])
        assert tri.GetArea()>1.0e-9, f"degenerate top triangle {i//3}"
        area += tri.GetArea()
        poly.AddGeometry(tri)
    return poly.UnionCascaded(), area

pave = json.loads(args.native_faces.read_text())
paving, paving_sum = footprint(pave["pave"])
works, whole_sum = footprint(pave["pave"]+pave["feather"])
h03 = rect(next(h for h in r4["heroes"] if h["id"]=="H03"))
n02row = next(r for r in plan["items"] if r["id"]=="N02")
n02 = road(dict(n02row,**next((r for r in r3["point_and_path_edits"] if r["id"]=="N02"),{})))
if not works.IsValid() or not paving.IsValid():
    raise RuntimeError("invalid actual footprint")
hclear = works.Distance(h03)
nclear = works.Distance(n02)
overlap = whole_sum-works.GetArea()
zmax = works.GetEnvelope()[3]
report = {
    "paving_triangles":len(pave["pave"])//3,
    "feather_triangles":len(pave["feather"])//3,
    "paving_area_m2":paving.GetArea(),
    "modified_footprint_area_m2":works.GetArea(),
    "triangles_overlap_m2":overlap,
    "h03_paving_clear_m":paving.Distance(h03),
    "h03_works_clear_m":hclear,
    "n02_paving_clear_m":paving.Distance(n02),
    "n02_works_clear_m":nclear,
    "south_boundary_world_z":zmax,
}
# Independent measured planning constraints, not inferred operational approval.
ok = hclear>=.40 and nclear>=4.60 and abs(overlap)<1e-5 and abs(zmax-168.0)<1e-4
report["held_clearance_pass"] = ok
print(json.dumps(report,indent=2))
raise SystemExit(not ok)
