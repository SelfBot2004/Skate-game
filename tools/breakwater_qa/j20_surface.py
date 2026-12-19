"""Generate the bounded J20/E06 grade fixture; keep both E03 arms separate."""
import argparse,json,math
from functools import lru_cache
from pathlib import Path
from j17_preflight import authored_at,get,polygon
from j17_turn_screen import add,dot,left,unit
from j19_mini_preflight import box,union
from junction_crossing_dependencies import plan_shapes
from j19_shared_grade import nominal_crown,lerp
from j19_surface_export import area, cross, derivative, ears, edges, insert, lattice_perimeter, macro_height, nearest, pnt, ring, ring_sets
TARGET=Path("examples/breakwater_r74/j20_preview/j20-surface.json")
PROOF=Path("docs/breakwater-docks/qa/j20-surface.json")
TERRAIN="Breakwater_Docks_R7_1_Terrain_and_Levels.json"
ARMS={"north":("E03",176.5,1.,3.5,1.30),"south":("E03",198.75,-1.,3.5,1.30),"east":("E06",9.75,-1.,2.75,0.)}
GRID=.36

def clean_ears(r):
    for i,u in enumerate(r):
        for j in range(i+2,len(r)):
            if math.dist(u,r[j])<2e-8:
                for piece in (r[i:j],r[j:]+r[:i]):
                    if len(piece)>=3 and abs(area(piece))>2e-8:
                        yield from clean_ears(piece)
                return
    yield from ears(r)


def analyze():
    source=get(TERRAIN); grid=source["grid"]
    profiles={q["id"]:q["stations_m_x_z_y"] for q in source["road_profiles"]}
    j=next(q["point_xz"] for q in get("R7_2_Traffic_and_Detail_Register.json")["junctions"] if q["id"]=="J20")
    keep,trim=None,None
    arms={}
    for k,(road,s,d,half,inset) in ARMS.items():
        p,y=authored_at(profiles[road],s)
        v=unit(add(authored_at(profiles[road],s+.12)[0],authored_at(profiles[road],s-.12)[0],-1))
        t=add((0,0),v,d); n=left(v)
        grade=(authored_at(profiles[road],s+.12*d)[1]-authored_at(profiles[road],s-.12*d)[1])/.24
        face=box(p,t,0,100,100); end=box(p,t,inset,100,100)
        keep=face if keep is None else keep.Intersection(face)
        trim=end if trim is None else trim.Intersection(end)
        arms[k]=(p,t,n,y,grade,half,inset)
    core=union(box(p,t,0,math.dist(p,j)+3,w) for p,t,_,_,_,w,_ in arms.values()).Intersection(keep)
    full=core.Buffer(2,24).Buffer(-2,24).Union(core).Intersection(keep)
    layers={k:(full if b==0 else full.Buffer(b,24)).Intersection(trim) for k,b in
            {"Carriageway":0,"KerbToe":.029,"Kerb":.16,"Footway":1.96,"Feather":2.61}.items()}
    formation=layers["Feather"]; contour=ring(formation); outer_samples=lattice_perimeter(contour,grid)
    reservations=sorted((formation.Distance(g),k) for k,_,g in plan_shapes(get("Breakwater_Docks_Masterplan_R7_1.json")) if k not in ("E03","E06"))
    if reservations[0][0]<.40:raise ValueError(reservations[:6])
    sections={}; previous=None
    for k,f in layers.items():
        sections[k]=f if previous is None else f.Difference(previous);previous=f
    east,et,en,ey,eg,ew,_=arms["east"]
    offsets=[-5.36,-4.71,-2.91,-2.779,-2.75,-1.85,-.24,0.,.24,1.85,2.75,2.779,2.91,4.71,5.36]
    def profile(u):
        w=abs(u);edge=ey-nominal_crown(ew)
        if w<=ew:return ey-nominal_crown(w)
        if w<=ew+.029:return edge+.12*(w-ew)/.029
        if w<=ew+.16:return edge+.12
        if w<=ew+1.96:return edge+.12+.015*(w-ew-.16)
        return macro_height(grid,add(east,en,u))
    heights=[profile(u) for u in offsets]
    edge_segments=edges(ring(full))
    def asphalt(p):
        # Crown/grade from each approved survey arm. Only E06 is physically joined.
        b=.64-.0035*(p[0]-j[0])
        den=1.
        for a,t,n,y,g,w,_ in arms.values():
            d=max(0.,dot(add(p,a,-1),t))
            if d>=8.:continue
            u=max(-w,min(w,dot(add(p,a,-1),n)))
            h=y+g*d-nominal_crown(u)
            if d<1e-8:return h
            f=((8.-d)/d)**2
            b+=f*h
            den+=f
        return b/den
    @lru_cache(maxsize=50000)
    def edge(p):
        ds=sorted(nearest(p,*e)[:2] for e in edge_segments)
        d,xy=ds[0]
        weight=[(max(0,1-(dd-d)/.3)**2,px) for dd,px in ds if dd<d+.3]
        return d,asphalt(xy),sum(w*asphalt(px) for w,px in weight)/sum(w for w,_ in weight)
    @lru_cache(maxsize=20000)
    def walk(ix,iz):
        d,_,y=edge((ix*GRID,iz*GRID))
        return y+.12+.015*(min(1.96,max(.16,d))-.16)
    def walkway(p):
        i,j=p[0]/GRID,p[1]/GRID; x,z=math.floor(i),math.floor(j); i,j=i-x,j-z
        a,b,c,d=walk(x,z),walk(x+1,z),walk(x+1,z+1),walk(x,z+1)
        return a+(b-a)*i+(c-b)*j if i>=j else a+(c-d)*i+(d-a)*j
    def z(p):
        side,edge_y,_=edge(p)
        if full.Contains(pnt(p)): value=asphalt(p)
        elif side<.029:value=edge_y+(walkway(p)-edge_y)*side/.029
        elif side<=1.96:value=walkway(p)
        else:
            f=min(1.,(side-1.96)/.65); f=f*f*(3-2*f)
            value=(1-f)*walkway(p)+f*macro_height(grid,p)
        d=max(0.,dot(add(p,east,-1),et))
        if d>=1.30:return value
        u=max(-5.36,min(5.36,dot(add(p,east,-1),en)))
        exact=lerp(offsets,heights,u)+d*eg
        f=d/1.30;f=f*f*(3.-2.*f)
        return (1-f)*exact+f*value
    portals={}
    pins=list(outer_samples)
    for k,(p,t,n,y,grade,half,inset) in arms.items():
        a=add(p,t,inset)
        portals[k]=dict(xz=p,inward_xz=t,right_xz=n,inset_m=inset,preview_xz=a,road=ARMS[k][0],chainage_m=ARMS[k][1],asphalt_half_m=half,formation_half_m=half+2.61)
        pins.extend(add(a,n,u) for u in (offsets if k=="east" else [-6.11,-5.46,-3.66,-3.529,-3.5,0,3.5,3.529,3.66,5.46,6.11]))
    regions={k:{"vertices":[]} for k in sections}; cache={}; areas={k:0. for k in sections}; slopes=areas.copy()
    # Near the seam, subdivide along the retained native cross-section
    # knots before triangulation. A skinny cell may otherwise straddle the
    # asymmetric derivative at the crown knot and fabricate an outlier.
    collar=box(east,et,-.10,.32,100.)
    stripes=[]
    def strip(a,b):
        return polygon([add(add(east,et,d),en,u) for d,u in [(-.10,a),(.32,a),(.32,b),(-.10,b)]])
    for u,v in zip(offsets,offsets[1:]):
        stripes.append(strip(u,v))
    stripes.extend([strip(-18.,offsets[0]),strip(offsets[-1],18.)])
    a,b,c,d=formation.GetEnvelope()
    for ix in range(math.floor(a/GRID),math.ceil(b/GRID)):
        for iz in range(math.floor(c/GRID),math.ceil(d/GRID)):
            x,v=ix*GRID,iz*GRID
            A,B,C,D=(x,v),(x+GRID,v),(x+GRID,v+GRID),(x,v+GRID)
            for cell in (polygon([A,B,C]),polygon([A,C,D])):
                if not formation.Intersects(cell):continue
                for k,s in sections.items():
                    inside=s.Intersection(cell)
                    if inside.IsEmpty():continue
                    pieces=[inside.Difference(collar)]
                    at_collar=inside.Intersection(collar)
                    if not at_collar.IsEmpty():
                        pieces.extend(at_collar.Intersection(k) for k in stripes)
                    for r in (r for p in pieces for r in ring_sets(p)):
                        if abs(area(r))<2e-8:continue
                        for face in clean_ears(insert(r,pins)):
                            if abs(area(list(face)))<2e-8:continue
                            coords=[]
                            for xz in face:
                                q=tuple(round(x,9) for x in xz)
                                if q not in cache:cache[q]=[round(q[0],8),round(z(q),8),round(q[1],8)]
                                coords.append(cache[q])
                            if cross(*[(x,y) for x,_,y in coords])<2e-8:continue
                            areas[k]+=area(list(face)); slopes[k]=max(slopes[k],derivative(*coords))
                            regions[k]["vertices"].extend(coords)
    for k,g in sections.items():
        if abs(areas[k]-g.GetArea())>2e-5:raise ValueError((k,areas[k],g.GetArea()))
    return (dict(status="J20_E06_CLOSED_ONE_ARM_JOIN",preview_inset_m=1.30,formation_xz=insert(contour,outer_samples),portals=portals,regions=regions),
            dict(formation_m2=round(formation.GetArea(),6),areas_m2=areas,max_grade_pct=slopes,nearest_reserved_m=dict((k,round(d,6)) for d,k in reservations[:8]),new_closed_footprint_only=True,
                 status="ANALYTIC_GRADE_ONLY_NEEDS_NATIVE_SEAM_AND_CAP_TESTS"))

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    for f,payload in zip((TARGET,PROOF),analyze()):
        content=json.dumps(payload,separators=(",",":"))+"\n"
        if a.verify:
            if f.read_text()!=content:raise SystemExit(str(f)+" differs")
        else:f.write_text(content)
