"""Fit a survey-constrained J19 asphalt grade outline; never emits mesh or opens holds."""
import argparse
from bisect import bisect_right
import json
import math
from pathlib import Path

from j19_mini_preflight import box, union
from j17_turn_screen import add, dot
from j17_preflight import get
from junction_crossing_dependencies import plan_shapes
from next_road_spans import point

QA=Path("docs/breakwater-docks/qa")
SOURCE=QA/"j19-mini-preflight.json"
WITNESS=QA/"j19-grade-native-witness.json"
TARGET=QA/"j19-shared-grade.json"
FIXTURES={"north":("E03WestClosedQA","69.75","69.5"),
          "south":("E03MidClosedQA","89.5","89.75"),
          "east":("E05WestRecoveredQA","12.25","12.5")}
ASPHALT_HALF=3.5
STEP=.20


def capture(log):
    prefix="J19_PORTALS "
    n,=[json.loads(x[len(prefix):]) for x in log.read_text().splitlines() if x.startswith(prefix)]
    result={}
    for k,(fixture,station,inside) in FIXTURES.items():
        sample=n[fixture]["rows"]
        result[k]={
            "fixture":fixture,"chainage_m":float(station),"interior_chainage_m":float(inside),
            "interior_quarter_m_y":{str(u): y for u,_,y in sample[inside]["samples"]},
        }
    return result


def lerp(x,y,u):
    k=max(0,min(len(x)-2,bisect_right(x,u)-1))
    return y[k]+(y[k+1]-y[k])*(u-x[k])/(x[k+1]-x[k])


def fit_portals(prior,native):
    out={}
    for k,q in prior["native_portals"].items():
        h={float(u):v for u,v in q["sampled_portal_surface_y"].items()}
        inner={float(u):v for u,v in native[k]["interior_quarter_m_y"].items()}
        assert set(h)==set(inner) and len(h)==11 and q["fixture"]==native[k]["fixture"] and q["chainage"]==native[k]["chainage_m"]
        grade={u:(h[u]-inner[u])/.25 for u in h}
        actual=max(abs(h[u]-inner[u]) for u in h)
        assert math.isclose(actual*1000.,q["max_native_level_delta_over_quarter_m_mm"],abs_tol=.00011)
        out[k]=(tuple(q["xz"]),tuple(q["inward_xz"]),tuple(q["native_right_xz"]),h,grade)
    return out


def plane(fit):
    p,q,r=(fit[k] for k in ("north","south","east"))
    y=p[3][0.]
    a,b=add(q[0],p[0],-1)
    c,d=add(r[0],p[0],-1)
    e,f=q[3][0.]-y,r[3][0.]-y
    det=a*d-b*c
    gradient=((e*d-f*b)/det,(a*f-c*e)/det)
    return lambda x: y+dot(gradient,add(x,p[0],-1))


def nominal_crown(u):
    d=abs(u)
    return .02*(d*d/.48 if d<.24 else d-.12)


def launch_profiles(fit):
    out={}
    for k,(p,t,n,h,s) in fit.items():
        # Exact native ray heights remain at all pins; interpolate between
        # asphalt-only pins. Add asphalt edge at +/-3.5 by extending the
        # measured final 2% crossfall .05m, without blending over the toe.
        asphalt_knots=[u for u in h if abs(u)<ASPHALT_HALF]
        x=sorted(asphalt_knots)
        for u in (-3.5,3.5):
            h[u]=h[math.copysign(3.45,u)]-.001
            s[u]=s[math.copysign(3.45,u)]
        x=sorted(x+[-3.5,3.5])
        out[k]=(p,t,n,x,[h[u]+nominal_crown(u) for u in x],[s[u] for u in x])
    return out


def field(q,base,length):
    def y(xz):
        num=base(xz)
        den=1.
        for p,t,n,knots,h,s in q.values():
            delta=add(xz,p,-1)
            d=dot(delta,t)
            if d>=length:continue
            z=max(-3.5,min(3.5,dot(delta,n)))
            yy=lerp(knots,h,z)-nominal_crown(z)+d*lerp(knots,s,z)
            if d<=1e-9:return yy
            w=((length-d)/d)**2
            den+=w
            num+=w*yy
        return num/den
    return y


def grid_domain(pavement,grid):
    b=pavement.GetEnvelope()
    ready=[]
    half=.04
    for tx in range(math.ceil(b[0]/grid),math.floor(b[1]/grid)+1):
        for tz in range(math.ceil(b[2]/grid),math.floor(b[3]/grid)+1):
            x,z=tx*grid,tz*grid
            delta=[(x-half,z),(x+half,z),(x,z-half),(x,z+half)]
            if all(pavement.Contains(point(p)) for p in delta):
                ready.append((x,z,delta))
    return ready


def grade_grid(domain,y):
    rows=[]
    for x,z,delta in domain:
        dx=(y(delta[1])-y(delta[0]))/.08
        dz=(y(delta[3])-y(delta[2]))/.08
        rows.append((100*math.hypot(dx,dz),x,z))
    rows.sort()
    top=rows[-1]
    return dict(columns=len(rows),max_grade_pct=round(top[0],6),x_z_at_max_pct=[round(v,4) for v in top[1:]],
                p95_grade_pct=round(rows[(len(rows)*95)//100][0],6))


def analyze(prior,witness):
    fit=fit_portals(prior,witness)
    base=plane(fit)
    profiles=launch_profiles(fit)
    j=next(q for q in get("R7_2_Traffic_and_Detail_Register.json")["junctions"] if q["id"]=="J19")["point_xz"]
    keep=None
    for p,t,*_ in fit.values():
        clip=box(p,t,0.,100.,100.)
        keep=clip if keep is None else keep.Intersection(clip)
    core=union(box(p,t,0.,math.dist(p,j)+2.,ASPHALT_HALF) for p,t,*_ in fit.values()).Intersection(keep)
    rows=[]
    for f in [0.,2.,4.,6.]:
        old=next(x for x in prior["variants"] if x["fillet_m"]==f)
        pavement=core if not f else core.Buffer(f,32).Buffer(-f,32).Union(core).Intersection(keep)
        assert math.isclose(pavement.GetArea(),old["asphalt_m2"],abs_tol=.00011)
        formation=pavement.Buffer(2.61,32).Intersection(keep)
        near=[]
        for k,l,g in plan_shapes(get("Breakwater_Docks_Masterplan_R7_1.json")):
            if k in {"E03","E05"}:continue
            d=formation.Distance(g)
            near.append((d,k,l))
        near.sort()
        reserve=[{"id":k,"layer":l,"distance_m":round(d,6)} for d,k,l in near[:8]]
        domain=grid_domain(pavement,STEP)
        for length in [4.,6.,8.]:
            y=field(profiles,base,length)
            seam=[]
            for p,t,n,x,h,s in profiles.values():
                for u,expected,grade in zip(x,h,s):
                    xy=add(p,n,u)
                    inward=add(xy,t,.01)
                    d=(y(inward)-y(xy))/.01
                    seam.append((abs(y(xy)-expected+nominal_crown(u)),abs(d-grade)))
            rows.append(dict(fillet_m=f,blend_m=length, asphalt_area_m2=old["asphalt_m2"],
                             nearest_reservations=reserve,
                             alternative_prior_turns_pass=sum(q["passes_centreline_proxy"] for q in old["turns"]),
                             seam_height_max_mm=round(max(x[0] for x in seam)*1000,8),
                             portal_grade_error_at_10mm_pct_points=round(max(x[1] for x in seam)*100,7),
                             grade=grade_grid(domain,y)))
    # Require a rounded return outline and keep all 8 prior proxy fits.
    # Minimize worst slope, then occupied area; a larger flat domain
    # cannot win simply by diluting the 95th-percentile statistic.
    acceptable=[q for q in rows if q["fillet_m"]>0. and q["alternative_prior_turns_pass"]==8
                and q["nearest_reservations"][0]["distance_m"]>=.4 and q["seam_height_max_mm"]<.001]
    accepted=min(acceptable,key=lambda q:(q["grade"]["max_grade_pct"],q["asphalt_area_m2"],q["grade"]["p95_grade_pct"]))
    p=accepted["fillet_m"]
    shell=core if not p else core.Buffer(p,32).Buffer(-p,32).Union(core).Intersection(keep)
    accepted["refined_grade_100mm"]=grade_grid(grid_domain(shell,.10),field(profiles,base,accepted["blend_m"]))
    ends={k:{"kerb_and_walk_portal_y_m":{str(u):round(h[u],8) for u in (-5.45,-4.56,-3.67,3.67,4.56,5.45)},
             "signed_portal_centre_inward_slope_pct":round(s[0.]*100.,7)} for k,(_,_,_,h,s) in fit.items()}
    return dict(status="ANALYTIC_ASPHALT_SURFACE_OUTLINE_KEEP_ALL_J19_HOLDS",
                prior_plan_and_native_evidence=str(SOURCE), asphalt_domain="one owner bounded by the previous exact portal half-planes",
                preferred=accepted, alternatives=rows, held_pedestrian_interface_pins=ends,
                constraints="Only asphalt height was fitted. Native kerb/walk pins (11 rays per portal including asphalt and walks) and plan envelopes remain independent. Complete return-ring walk grades, drainage saddle inspection, real vehicle wheel sweeps and native no-double-floor witnesses before building/opening any junction.")


def main():
    p=argparse.ArgumentParser(description=__doc__)
    g=p.add_mutually_exclusive_group()
    g.add_argument("--capture",type=Path)
    g.add_argument("--verify",action="store_true")
    a=p.parse_args()
    report=capture(a.capture) if a.capture else analyze(json.loads(SOURCE.read_text()),json.loads(WITNESS.read_text()))
    payload=json.dumps(report,indent=2,sort_keys=True)+"\n"
    if a.verify and TARGET.read_text()!=payload:raise SystemExit("J19 analytic grade evidence changed")
    print(payload,end="")

if __name__=="__main__":main()
