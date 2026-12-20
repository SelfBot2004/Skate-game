"""Source-exact W402 east mouth plane screen, no native mount or route release."""
import json
import math
from pathlib import Path
from w402_lower_extension_screen import CLEAR, context, footprint_checks, get, polygon, union

ROOT = Path("docs/breakwater-docks/qa")
SOURCE = ROOT/"w402-east-original-source.json"
WIDTH = 3.25
GRADE = .053

def screen(result_with_mesh=False):
    native=json.loads(SOURCE.read_text())
    regions=native["triangles"]
    assert native["actual_native_cut_matches"]
    a,v,_,guards,land=context()
    guards.pop("W402LowerFootway")
    ortho=(-v[1],v[0])
    grid=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["grid"]

    def terrain(x,z):
        px=(x-grid["x_origin"])/grid["step"]
        pz=(z-grid["z_origin"])/grid["step"]
        i,j=math.floor(px),math.floor(pz)
        tx,tz=px-i,pz-j
        r=grid["rows_z_cols_x"]
        p,q,b,d=r[j][i],r[j][i+1],r[j+1][i],r[j+1][i+1]
        return p+(q-p)*tx+(b-p)*tz if tx+tz<=1. else d+(b-d)*(1.-tx)+(q-d)*(1.-tz)

    pin={}
    outer_pins={}
    actual_xz={}
    for face in regions["Pavement"]:
        for vert in face["v"]:
            if vert["offset_m"]==-1.25:
                p=vert["xyz"]; s=vert["station_m"]
                assert s not in pin or pin[s]==p
                pin[s]=p
    for face in regions["SouthTie"]:
        for vert in face["v"]:
            if vert["offset_m"]==-1.5:
                p=vert["xyz"]; s=vert["station_m"]
                assert s not in outer_pins or outer_pins[s]==p
                outer_pins[s]=p
    for faces in regions.values():
        for face in faces:
            for vert in face["v"]:
                u=vert["offset_m"]
                if not -1.5<=u<=-1.25: continue
                s=vert["station_m"]
                xyz=vert["xyz"]
                real=xyz[0],xyz[2]
                band=actual_xz.setdefault(s,{})
                assert u not in band or band[u]==real
                band[u]=real
    knots=sorted(pin)
    assert knots==native["knots_m"] and sorted(outer_pins)==knots
    original_offsets=sorted(actual_xz[knots[0]])
    assert all(sorted(band)==original_offsets for band in actual_xz.values())

    def xz(s,u):
        xyz=pin[s]
        if u in actual_xz[s]: return actual_xz[s][u]
        if -1.5<u<-1.25:
            for a,b in zip(original_offsets,original_offsets[1:]):
                if a<u<b:
                    p,q=actual_xz[s][a],actual_xz[s][b]
                    t=(u-a)/(b-a)
                    return tuple(x+(y-x)*t for x,y in zip(p,q))
        d=u+1.25
        return (xyz[0]+d*ortho[0],xyz[2]+d*ortho[1])

    def ramp(s,u):
        x,z=xz(s,u)
        if u==-1.25: return (x,pin[s][1],z)
        out=xz(s,-4.5)
        floor=terrain(*out)
        z0=terrain(out[0]-.002*ortho[0],out[1]-.002*ortho[1])
        z1=terrain(out[0]+.002*ortho[0],out[1]+.002*ortho[1])
        m0=(z1-z0)/.004*WIDTH
        m1=-.012*WIDTH
        t=(u+4.5)/WIDTH
        # cubic Hermite: zero-height mismatch; derivative lands at actual deck crossfall.
        y=(2*t**3-3*t*t+1)*floor+(t**3-2*t*t+t)*m0+(-2*t**3+3*t*t)*pin[s][1]+(t**3-t*t)*m1
        return (x,y,z)

    def planner_grad(a,b,c):
        e=[b[k]-a[k] for k in range(3)]; f=[c[k]-a[k] for k in range(3)]
        normal=(e[1]*f[2]-e[2]*f[1],e[2]*f[0]-e[0]*f[2],e[0]*f[1]-e[1]*f[0])
        return math.hypot(normal[0],normal[2])/abs(normal[1])

    us=sorted(set([-4.5+.0625*j for j in range(53)]+original_offsets))
    prof=[[ramp(s,u) for u in us] for s in knots]
    max_grade=0.; witness={}
    tri=[]
    world_faces=[]
    for i in range(1,len(knots)):
        for j in range(1,len(us)):
            quad=(prof[i-1][j-1],prof[i][j-1],prof[i][j],prof[i-1][j])
            for face in ((quad[0],quad[1],quad[2]),(quad[0],quad[2],quad[3])):
                grade=planner_grad(*face)
                if grade>max_grade:
                    max_grade=grade
                    witness={"s":[knots[i-1],knots[i]],"u":[us[j-1],us[j]],"grade_ratio":grade}
                tri.append([(p[0],p[2]) for p in face])
                world_faces.append(face)
    footprint=union(tri)
    clear=footprint_checks(footprint,[(key,p,p.GetEnvelope()) for key,p in guards.items()],5.)
    original=lambda sub: union([[(w["xyz"][0],w["xyz"][2]) for w in tr["v"]]
                                for key in sub for tr in regions[key]])
    owned=original(("SouthTie","SouthKerb"))
    protected=original(("Pavement",))
    report = dict(scope="SOURCE_EXACT_PROJECTION_ONLY_NO_NATIVE_WELD_OR_RELEASE",
                source_rings=len(knots),hypothetical_triangles=len(tri),retained_pavement_faces=len(regions["Pavement"]),
                replace_shoulders_and_kerbs_faces=len(regions["SouthTie"])+len(regions["SouthKerb"]),
                xz_area_m2=footprint.GetArea(),old_owned_area_m2=owned.GetArea(),
                old_owned_uncovered_area_m2=owned.Difference(footprint).GetArea(),
                protected_pavement_overlap_m2=protected.Intersection(footprint).GetArea(),
                max_resultant_face_grade_ratio=max_grade,max_grade_witness=witness,
                grade_gate_ratio=GRADE,passed_grade=max_grade<=GRADE,
                nearest_guard_m={key:d for d,key in clear[:8]},guards=len(guards),
                land=bool(land.Contains(footprint)),nearest_road_gate_m=CLEAR,
                exact_deck_edge_y_minmax_m=[min(p[1] for p in pin.values()),max(p[1] for p in pin.values())])

    if result_with_mesh:
        report["candidate_faces"]=world_faces
        report["original_pavement_faces"]=regions["Pavement"]
        report["original_replaced_face_indices"]={k:[f["face_index"] for f in regions[k]] for k in ("SouthTie","SouthKerb")}
        report["deck_edge_ring"]=[{"s":s,"xyz":pin[s]} for s in knots]
        report["outer_ring"]=[{"s":s,"xyz":ramp(s,-4.5)} for s in knots]
        report["original_cut_outer_ring"]=[{"s":s,"xyz":outer_pins[s]} for s in knots]
        report["knots"]=knots
        report["profile_rows"]=prof
    return report


if __name__=="__main__":
    print(json.dumps(screen(),indent=2))
