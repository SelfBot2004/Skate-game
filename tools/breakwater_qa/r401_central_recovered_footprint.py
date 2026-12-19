"""Evaluate actual Godot collider footprints against the CP22 planning source."""
import json
import pathlib
import sys
from osgeo import ogr

native = json.loads(pathlib.Path(sys.argv[1]).read_text())
source = pathlib.Path(sys.argv[2])
long_pass = "--long" in sys.argv[3:]
north_pass = "--north" in sys.argv[3:]
if long_pass and north_pass:
    raise ValueError("Choose one fixture")
def doc(filename):
    return json.loads((source / filename).read_text())

def line(coords):
    geom = ogr.Geometry(ogr.wkbLineString)
    for x, y in coords:
        geom.AddPoint_2D(x, y)
    return geom

def poly(coords):
    ring = ogr.Geometry(ogr.wkbLinearRing)
    for x, y in coords:
        ring.AddPoint_2D(x, y)
    ring.CloseRings()
    geom = ogr.Geometry(ogr.wkbPolygon)
    geom.AddGeometry(ring)
    return geom

def union(parts):
    geoms = ogr.Geometry(ogr.wkbMultiPolygon)
    for points in parts:
        p = poly(points)
        if p.GetArea() > 1e-10:
            geoms.AddGeometry(p)
    return geoms.UnionCascaded()

formation = union(native["formation"])
asphalt = union(native["asphalt"])
caps = union(native["caps"])
plan = doc("Breakwater_Docks_Masterplan_R7_1.json")
traffic = doc("R7_2_Traffic_and_Detail_Register.json")
overlay = doc("R7_4_Integration_and_Stunt_Register.json")
protected = {}
protected_paths = {"K5-03", "K5-04", "R403"}
if long_pass or north_pass:
    protected_paths.update(("W404", "K5-02"))
if north_pass:
    protected_paths.add("W402")
for item in plan["items"]:
    if item["id"] in protected_paths:
        protected[item["id"]] = line(item["points"]).Buffer(item["width"] / 2)
    elif item["layer"] in {"buildings", "yards", "parking", "stunt_envelopes", "waste"}:
        g = item.get("geometry", {})
        if g.get("type") == "Polygon":
            protected[item["id"]] = poly(g["coordinates"][0])
        elif len(item.get("bounds", [])) == 4:
            x0, y0, x1, y1 = item["bounds"]
            protected[item["id"]] = poly([(x0,y0),(x1,y0),(x1,y1),(x0,y1)])
for row in overlay["ground_stunt_assembly_register"]:
    protected[row["id"]] = poly(row["envelope_polygon_xz"])
    protected[row["id"] + "-access"] = line(row["access_link_xz"]).Buffer(.59)
for row in traffic["physical_crossing_candidates"]:
    if row["road"] == "R401":
        for i, ends in enumerate(row["ends"]):
            protected[row["id"] + "-" + str(i)] = line(ends).Buffer(6.0)
for row in traffic["junctions"]:
    if "R401" in row["roads"]:
        point = ogr.Geometry(ogr.wkbPoint)
        point.AddPoint_2D(*row["point_xz"])
        protected[row["id"]] = point.Buffer(8.)
checks = [(key, min(formation.Distance(g), caps.Distance(g)),
           formation.Intersection(g).GetArea() + caps.Intersection(g).GetArea())
          for key, g in protected.items()]
overlap = [(key,area) for key,_,area in checks if area > 1e-8]
print(json.dumps({"formation_m2": formation.GetArea(), "asphalt_m2": asphalt.GetArea(),
                  "cap_m2": caps.GetArea(), "caps": len(native["caps"]),
                  "protected_footprints": len(checks),
                  "nearest_m": {key:dist for key,dist,_ in sorted(checks,key=lambda x:x[1])[:12]},
                  "overlap": overlap},indent=2))
assert all(g.IsValid() and not g.IsEmpty() for g in [formation, asphalt, caps])
assert formation.GetGeometryName() == "POLYGON"
if north_pass:
    assert 615. < formation.GetArea() < 640. and 342. < asphalt.GetArea() < 351.
    assert min(d for _,d,_ in checks) >= .40
elif long_pass:
    assert 1010. < formation.GetArea() < 1060. and 575. < asphalt.GetArea() < 592.
    assert min(d for _,d,_ in checks) >= .40
else:
    assert 174.7 < formation.GetArea() < 175.8 and 83.7 < asphalt.GetArea() < 84.3
assert len(native["caps"]) == 2 and not overlap
