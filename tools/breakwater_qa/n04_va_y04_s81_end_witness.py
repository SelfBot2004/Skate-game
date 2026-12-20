"""Test direct old-to-new transverse locks and bound the existing source void."""
import json
import struct

from n04_va_y04_s81_hard_rim import geometry, height, ogr, points, segments
from n04_va_y04_s81_relocated_rim import LIMIT, QA
from n04_va_y04_mounted_cut_bound import area, polygon, union, xz


def run():
    native=json.loads((QA/"n04-va-y04-s81-wider-source-native.json").read_text())
    assert not native["failures"] and (native["locked_gate_native_hits"],
                    native["original_held_panel_native_hits"])==(10,12)
    faces=native["native_triangles"]
    src=[(k,i,f,g) for k,fs in faces.items() for i,f in enumerate(fs)
         if area(g:=polygon([xz(v) for v in f]))>1e-10]
    hard=union(g for k,_,_,g in src if "Footway" in k)
    cap=union(g for k,_,_,g in src if "TieInCaps" in k)
    support=union(g for _,_,_,g in src)
    r=next(t for t in json.loads((QA/"n04-va-y04-s81-wider-lateral.json").read_text())["trials"]
           if t["rim_x"]==-80.65)
    front,back=r["front"],r["back"]
    outline=polygon([xz(v) for v in front+back[::-1]])
    parts=[]
    miss=outline.Difference(support)
    pending=[miss]
    while pending:
        piece=pending.pop()
        if piece.GetGeometryName()=="MULTIPOLYGON":
            pending.extend(piece.GetGeometryRef(i).Clone() for i in range(piece.GetGeometryCount()))
        elif area(piece)>1e-12:
            p=piece.PointOnSurface()
            at=tuple(struct.unpack("f",struct.pack("f",x))[0] for x in p.GetPoint_2D())
            p=geometry(ogr.wkbPoint,[at])
            assert piece.Contains(p)
            hits=[]
            for i,(a,b,c,d) in enumerate(zip(front,back,front[1:],back[1:])):
                for j,tri in enumerate(((a,b,c),(b,d,c))):
                    if polygon([xz(v) for v in tri]).Contains(p):
                        hits.append((2*i+j,height(tri,at)))
            assert len(hits)==1 and not support.Intersects(p)
            parts.append(dict(xz=at, area_m2=area(piece), extent=piece.GetEnvelope(),
                              predicted_surface_height_m=hits[0][1], draft_owner_index=hits[0][0],
                              old_owner_count=0,draft_owner_count=len(hits),
                              clearance_to_hard_m=p.Distance(hard),clearance_to_cap_m=p.Distance(cap)))
    results=[]
    for label,zs in (("lower_z",[220.20,220.25,220.30,220.35]),
                     ("upper_z",[223.,223.05,223.10,223.15])):
        for z in zs:
            a=min(points(hard.Intersection(geometry(ogr.wkbLineString,[(-81.,z),(-79.25,z)]))))
            ps=list(segments([a,(-80.65,z)],src))
            steep=[p for p in ps if p.get("slope_percent",0)>LIMIT]
            results.append(dict(end=label,z=z,overgrade_m=sum(p["length_m"] for p in steep),
                                worst=max((p["slope_percent"] for p in steep),default=0.),eligible=False))
    return dict(scope="OFFLINE_END_LOCKS_REJECTED_SOURCE_VOID_TARGET_ONLY",credit_m=0,
                captured_cap_overlap_m2=area(outline.Intersection(cap)),locks=results,voids=parts)


if __name__=="__main__":
    print(json.dumps(run(),indent=2))
