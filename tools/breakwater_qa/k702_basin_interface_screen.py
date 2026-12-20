"""K7-02 basin-to-leaf owner and packed deck grade screen, not a native join."""
from pathlib import Path
from struct import pack, unpack
import json, math
from e05_pc18_approach_grade import macro
from k702_protected_gap_plan import box, build_guard_index, footprint_checks, get, polygon as raw_polygon

QA = Path("docs/breakwater-docks/qa")
START, END = 224., 227.61301329180446
L, R, Z = -252.363006591796875, -248.75, 342.

def f32(y):
    return unpack("=f", pack("=f", y))[0]

def polygon(q):
    return raw_polygon([(f32(x),f32(z)) for x,z in q])


def smooth(t):
    return t*t*(3.-2.*t)

def point(y0,y1,t,u):
    # A lateral reversal across the whole gap, not a flat overlap or a step.
    x=f32(L+(R-L)*t)
    centre=f32(y0+(y1-y0)*t)
    c= -.012+.024*smooth(t)
    return x,f32(centre+c*u),f32(Z+u)

def grad(a,b,c):
    ax,ay,az=(b[i]-a[i] for i in range(3))
    bx,by,bz=(c[i]-a[i] for i in range(3))
    det=ax*bz-bx*az
    assert abs(det)>0
    j=(ay*bz-by*az)/det
    k=(ax*by-bx*ay)/det
    return abs(j),abs(k),math.hypot(j,k)

def report():
    native=json.loads((QA/"k702-walk-exact.json").read_text())
    basin=native["walk"]["K702BasinPromenade"]
    new=box(L,R,2.)
    safe=box(L-1.25,R+1.25,2.)
    def area(g):
        return g.GetArea() if g.GetDimension()>=2 else 0.
    fades={i:area(new.Intersection(polygon(q))) for i,q in enumerate(basin["cut"])}
    fades={i:a for i,a in fades.items() if a>0.}
    assert list(fades)==list(range(len(basin["cut"])-4,len(basin["cut"])))
    assert sum(fades.values())==4.0
    left_cap=[polygon(q) for q in basin["caps"]]
    left_cap_distance=min(new.Distance(q) for q in left_cap)
    assert left_cap_distance>=.13
    right_expected_cap=box(R+.22-.06,R+.22+.06,1.91)
    assert new.Distance(right_expected_cap)>=.15999
    guards,land=build_guard_index(get("Breakwater_Docks_Masterplan_R7_1.json")["items"],
                                 get("R7_2_Traffic_and_Detail_Register.json"))
    guards.pop("K7-02")
    for stem in ("k702-walk-exact","k701-walk-exact","k704-walk-exact","w401-staff-exact"):
        source=json.loads((QA/(stem+".json")).read_text())
        for label, r in source["walk"].items():
            if label=="K702BasinPromenade":
                # Exempt only the exact last four fades; the native caps remain checked separately.
                cuts=[q for i,q in enumerate(r["cut"]) if i not in fades]
                assert all(area(new.Intersection(polygon(q)))==0. for q in cuts)
                continue
            g=None
            for q in r["cut"]+r["caps"]:
                p=polygon(q)
                g=p if g is None else g.Union(p)
            guards[label]=g
        for f in ("exact_prior_road_cuts","exact_prior_road_caps"):
            for i,q in enumerate(source.get(f,[])):
                guards[f"{stem}:{f}:{i}"]=polygon(q)
    index=[(k,g,g.GetEnvelope()) for k,g in guards.items()]
    near=footprint_checks(safe,index,60.)
    assert near and near[0][0]>=.4 and land.Contains(safe)
    y0,y1=macro((L,Z))+.085,macro((R,Z))+.116
    vals=[]
    offsets=[-1.75,-1.3125,-.875,-.4375,0.,.085,.4375,.875,1.3125,1.75]
    rows=[[point(y0,y1,i/32,u) for u in offsets] for i in range(33)]
    for a,b in zip(rows,rows[1:]):
        for j in range(len(offsets)-1):
            vals+= [grad(a[j],b[j],a[j+1]),grad(a[j+1],b[j],b[j+1])]
    maxima=[max(q[i] for q in vals)*100 for i in range(3)]
    assert maxima[2]<=5.3
    return dict(scope="OFFLINE_PACKED_DECK_GRADE_AND_OWNER_SCREEN_NO_MOUNT_NO_CREDIT",
                survey_s_m=[START,END],survey_gap_m=END-START,emitted_xz=[[L,Z],[R,Z]],
                clear_m=3.5,conservative_formation_m2=new.GetArea(),native_basin_fade_quads=fades,
                native_retained_basin_cut_overlap_m2=0.,native_basin_closest_cap_m=left_cap_distance,
                right_nominal_cap_clearance_m=new.Distance(right_expected_cap),
                shoreline_buffer_m=safe.Distance(land.Boundary()),other_footprints_checked=len(index),
                nearest_other_allowance_guards=near[:6],deck_faces=len(vals),
                packed_deck_max_longitudinal_cross_combined_percent=maxima,
                sampled_deck_edge_profile_delta_mm=[1000*(rows[-1][j][1]-rows[0][j][1]) for j in [0,4,-1]],
                native_right_ring_kerbs_and_retained_macro_unverified=True,
                requires_common_opt_in_host_with_exact_panel_union=True)

if __name__=="__main__":
    print(json.dumps(report(),indent=2))
