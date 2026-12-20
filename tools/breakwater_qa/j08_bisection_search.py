"""Exact compact J08 non-isotropic midpoint bisection search."""
import json
import sys
from pathlib import Path
from itertools import product
from math import prod
from j08_macro_source_cut import area, flatten, ogr, poly, world_float32

Q = Path("docs/breakwater-docks/qa")


def read(name):
    return json.loads((Q / ("j08-native-"+name+".json")).read_text())


def room():
    request, plan, source = [read("macro-"+x) for x in ("request","plan","source")]
    m = ogr.Geometry(ogr.wkbMultiPolygon)
    for q in request["downstream_cut_quads"]:
        m.AddGeometry(poly(q))
    cutter = m.UnionCascaded()
    support, points = {}, {}
    for w,p in zip(request["witnesses"], plan["witnesses"], strict=True):
        assert w["index"] == p["index"]
        x,_,z = w["old"][3]
        v = ogr.Geometry(ogr.wkbPoint)
        v.AddPoint_2D(x,z)
        points[w["index"]] = v
        for i in p["before"]:
            support.setdefault(i,[]).append(w["index"])
    return cutter, source, points, support


def gen():
    cut, source, points, support = room()
    cases = []
    for row in source["faces"]:
        oid = row["source_triangle"]
        if oid not in support:
            continue
        seen = set()
        def visit(t, depth):
            t32=world_float32(t)
            k=min(tuple(tuple(v) for v in t32[i:]+t32[:i]) for i in range(3))
            if k in seen:
                return
            seen.add(k)
            g=poly(flatten(t32))
            if not g.IsValid() or not area(g):
                return
            hits=[i for i in support[oid] if g.Contains(points[i])]
            if not hits:
                return
            if not area(g.Intersection(cut)):
                for j in range(3):
                    cases.append(dict(source=oid,depth=depth,face=t32[j:]+t32[:j],witnesses=hits))
            if depth==5:
                return
            for j in range(3):
                a,b,c=t[j:]+t[:j]
                m=[(x+y)*.5 for x,y in zip(a,b)]
                visit([a,m,c],depth+1)
                visit([m,b,c],depth+1)
        visit(row["world"],0)
    previous=read("dyadic-mixed-rotation")[0][1]
    for key,replacement in previous.items():
        oid=int(key)
        for t in replacement["triangles_world_float32"]:
            g=poly(flatten(t))
            hits=[i for i in support[oid] if g.Contains(points[i])]
            if not hits or area(g.Intersection(cut)):
                raise ValueError("prior coupon no longer safe")
            cases.append(dict(source=oid,depth=-1,face=t,witnesses=hits))
    return cases


def solve(cases, observation):
    prior={82,83,86,90,94,95}
    cut,_,points,support=room()
    good={int(k):(set(v["hit"]),set(v["exact"])) for k,v in observation.items()}
    all_eligible=sorted({w for _, exact in good.values() for w in exact})
    picks=[]
    by_source={}
    for oid, required in support.items():
        req=set(required)
        options=[i for i,c in enumerate(cases) if c["source"]==oid and good[i][0]]
        proj={i:poly(flatten(cases[i]["face"])) for i in options}
        current=tuple(i for i in options if cases[i]["depth"]==-1)
        def score(pick):
            hit=set().union(*(good[i][0] for i in pick))
            exact=set().union(*(good[i][1] for i in pick))
            return (len(prior & req & exact),len(hit),len(exact),-len(pick))
        def feasible(i, used):
            if area(proj[i].Intersection(cut)):
                return False
            for j in used:
                if area(proj[i].Intersection(proj[j])):
                    return False
                if any(proj[i].Intersects(points[w]) for w in good[j][0]):
                    return False
                if any(proj[j].Intersects(points[w]) for w in good[i][0]):
                    return False
            return True
        for seed in [None]+[i for i in options if good[i][1]]:
            used=[] if seed is None else [seed]
            order=sorted(options,key=lambda i:score((i,)),reverse=True)
            for i in order:
                covered=set().union(*(good[k][0] for k in used))
                if good[i][0] <= covered or not feasible(i,used):
                    continue
                used.append(i)
            if score(used)>score(current):
                current=tuple(used)
        # Small exact combinations deserve a constructive coverage search:
        # greedily taking a large nonexact triangle can block compatible fixes.
        achievable=sorted(set().union(*(good[i][1] for i in options)))
        combos=[[i for i in options if w in good[i][1]] for w in achievable]
        def fill(used):
            pending=req-set().union(*(good[i][0] for i in used))
            if not pending:
                return tuple(used)
            eligible={w:[i for i in options if w in good[i][0] and feasible(i,used)] for w in pending}
            k=min(eligible,key=lambda w:(len(eligible[w]),w))
            for i in eligible[k]:
                result=fill(used+[i])
                if result:
                    return result
            return None
        if 0<len(combos)<=3 and prod(map(len,combos))<=64 and score(current)[2]<len(achievable):
            for initial in product(*combos):
                used=list(dict.fromkeys(initial))
                if not all(feasible(i,used[:j]) for j,i in enumerate(used)):
                    continue
                trial=fill(used)
                if trial is not None and score(trial)>score(current):
                    current=trial
                    break
        picks.extend(current)
        by_source[oid]={"single_exact":sorted(set().union(*(good[i][1] for i in options))),
                        "chosen":list(current),"score":score(current)}
    shape=[poly(flatten(cases[i]["face"])) for i in picks]
    return {"case_count":len(cases),"single_exact":all_eligible,"by_source":by_source,
            "projected_cut_overlap_m2":sum(area(s.Intersection(cut)) for s in shape),
            "projected_pair_overlap_m2":sum(area(g.Intersection(h)) for i,g in enumerate(shape) for h in shape[i+1:]),
            "faces":[cases[i]["face"] for i in picks]}


if __name__=="__main__":
    result=gen() if len(sys.argv)==1 else solve(*(json.loads(Path(p).read_text()) for p in sys.argv[1:]))
    print(json.dumps(result,separators=(",",":")))
