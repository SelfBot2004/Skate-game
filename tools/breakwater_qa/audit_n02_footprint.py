#!/usr/bin/python3
"""Native collider projection versus the documented N02 hold registries."""
import argparse
import json
from pathlib import Path
from osgeo import ogr
from itertools import combinations

p=argparse.ArgumentParser()
p.add_argument("source_docs",type=Path)
p.add_argument("native_faces",type=Path)
p.add_argument("--stations",nargs=2,type=float,default=[75.,138.])
p.add_argument("--works-half-width",type=float,default=6.6)
a=p.parse_args()
def read(s): return json.loads((a.source_docs/(s+".json")).read_text())
source=read("Breakwater_Docks_Masterplan_R7_1")
r2=read("R7_2_Traffic_and_Detail_Register")
r3=read("R7_3_Whole_Map_Corrections")
r4=read("R7_4_Integration_and_Stunt_Register")
grades=read("Breakwater_Docks_R7_1_Terrain_and_Levels")
by={r["id"]:r for r in source["items"]}
override={r["id"]:r for r in r3["point_and_path_edits"]}

def polygon(pts):
    r=ogr.Geometry(ogr.wkbLinearRing)
    for x,z in pts:r.AddPoint_2D(x,z)
    r.CloseRings()
    q=ogr.Geometry(ogr.wkbPolygon)
    q.AddGeometry(r)
    return q
def rect(q):
    x0,z0,x1,z1=q
    return polygon([(x0,z0),(x1,z0),(x1,z1),(x0,z1)])
def segment(points):
    line=ogr.Geometry(ogr.wkbLineString)
    for p in points:line.AddPoint_2D(*p)
    return line
def xy(p):
    g=ogr.Geometry(ogr.wkbPoint)
    g.AddPoint_2D(*p)
    return g
def room(r):
    q=dict(by[r]);q.update(override.get(r,{}))
    if r=="H03":q.update(next(h for h in r4["heroes"] if h["id"]==r))
    return rect(q["bounds"])
def section(stations):
    profile=next(x["stations_m_x_z_y"] for x in grades["road_profiles"] if x["id"]=="N02")
    def sample(s):
        row, nxt= next((p,q) for p,q in zip(profile,profile[1:]) if p[0]<=s<=q[0])
        t=(s-row[0])/(nxt[0]-row[0])
        return [row[k]+(nxt[k]-row[k])*t for k in (1,2)]
    s0,s1=stations
    arr=[sample(s0), *[p[1:3] for p in profile if s0<p[0]<s1],sample(s1)]
    return arr,sample
mesh=json.loads(a.native_faces.read_text())
projections={}
mesh_area={}
for kind, records in mesh.items():
    multi=ogr.Geometry(ogr.wkbMultiPolygon)
    mesh_area[kind]=0.0
    for r in records:
        faces=r["faces"]
        assert len(faces)%3==0
        for i in range(0,len(faces),3):
            poly=polygon([(x,z) for x,_,z in faces[i:i+3]])
            area=poly.GetArea()
            if area<1e-7:continue # truly vertical facets
            mesh_area[kind]+=area
            multi.AddGeometry(poly)
    projections[kind]=multi.UnionCascaded()
full=ogr.Geometry(ogr.wkbMultiPolygon)
for q in projections.values():
    if q.GetGeometryName()=="POLYGON":
        full.AddGeometry(q)
    else:
        for child in q:full.AddGeometry(child)
full=full.UnionCascaded()
assert full.IsValid()
sites={name:room(name) for name in ("H03","B10","Y08")}
clearances={name:{"clear_m":full.Distance(g),"overlap_m2":full.Intersection(g).GetArea()} for name,g in sites.items()}
arr,sample=section(a.stations)
line=segment(arr)
reserve=line.Buffer(a.works_half_width+0.015,32)
sector_overlap={f"{x}/{y}":projections[x].Intersection(projections[y]).GetArea() for x,y in combinations(projections,2)}
# Area greater than this tiny allowance represents a real overlap in the
# widths, not a vanishing shared boundary at single-precision survey coords.
same_sector_overlap={k:mesh_area[k]-q.GetArea() for k,q in projections.items()}
hold_rows={}
for row in r2["physical_crossing_candidates"]:
    if row["id"] not in ("PC12","PC37"):continue
    q=xy(row["point_xz"])
    ends=row["ends"][0]
    sl=segment(ends)
    hold_rows[row["id"]]={"map_hold":row["status"],"station_m":row["chainage_m"],
        "centre_on_native_road":projections["road"].Distance(q)<.1,
        "kerb_projection_touch_m":projections["kerb"].Intersection(sl).Length(),
        "native_road_cross_section_m":projections["road"].Intersection(sl).Length(),
        "distance_from_segment_caps_m":[q.Distance(xy(arr[end])) for end in [0,-1]]}
outside=full.Difference(reserve).GetArea()
topology=full.GetGeometryCount()
ok= all(x["overlap_m2"]<.0005 for x in clearances.values()) and outside<.01 and all(x<.002 for x in sector_overlap.values()) and all(x<.002 for x in same_sector_overlap.values()) and all(h["centre_on_native_road"] for h in hold_rows.values())
report={"static_pass":ok,"scoped_road_stations_m":a.stations,"actual_works_area_m2":full.GetArea(),
"actual_shape_bounds":list(full.GetEnvelope()),"geospatial_projection_outside_buffer_m2":outside,
"geospatial_projection_parts_at_root":topology,"mutual_projected_overlap_m2":sector_overlap,
"self_projected_overlap_m2":same_sector_overlap,
"actual_clearances":clearances,"crossings_held":hold_rows}
print(json.dumps(report,indent=2))
raise SystemExit(not ok)
