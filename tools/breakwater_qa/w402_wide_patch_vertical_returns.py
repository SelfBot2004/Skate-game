"""Optional closed return-riser geometry. Reuses packed floors, does not move hard anchors."""
import argparse,base64,hashlib,json,math,zlib
from collections import Counter
from pathlib import Path
from osgeo import ogr
from w402_east_actual_macro_audit import f32,from_xyz
from w402_lower_extension_screen import polygon
from w402_relocated_native_baseline_audit import evaluate


def edges(tris):
    def t(p):return (p[0],p[2])
    return Counter(tuple(sorted((t(a),t(b)))) for f in tris for a,b in zip(f,f[1:]+f[:1]))


def normal(f):
    a,b,c=f
    x,y,z=[q-p for p,q in zip(a,b)]
    s,t,u=[q-p for p,q in zip(a,c)]
    return (y*u-z*t,z*s-x*u,x*t-y*s)


def run(native,wide,mouth,foundation_depth_m=0.0):
    raw=zlib.decompress(base64.b85decode(native['payload']))
    assert hashlib.sha256(raw).hexdigest()==native['sha256'] and len(raw)==native['bytes']
    capture=json.loads(raw)
    original=[tuple(tuple(f32(x) for x in p) for p in tri) for s in capture['exact_cells'] for tri in s['original_base_input']]
    old_planes=[(list(t),polygon(from_xyz(t))) for t in sorted(set(original))]
    outer={(x,z):y for x,y,z in wide['exterior_rim_xyz']}
    grade=[tuple(tuple(f32(x) for x in p) for p in f) for f in mouth['candidate_faces']]
    source=[tuple(tuple(p) for p in f) for f in wide['would_be_retained_triangles']]
    toes=[set((f32(p[0]),f32(p[2])) for p in row) for row in (mouth['profile_rows'][0],mouth['profile_rows'][-1])]
    graded_y={(x,z):y for f in grade for x,y,z in f}
    outer_edge_corners={(f32(q['xyz'][0]),f32(q['xyz'][2])) for q in (mouth['outer_ring'][0],mouth['outer_ring'][-1])}
    e1,e2=edges(grade),edges(source)
    shared={e for e in e1.keys() & e2.keys() if e1[e]==e2[e]==1}
    lips=[]
    for side in toes:
        lips.append(sorted(e for e in shared if all(v in side for v in e)))
    lip_vertices={q for part in lips for e in part for q in e}
    low={}
    for p in sorted(lip_vertices):
        if p in outer_edge_corners:
            y=graded_y[p]
        elif p in outer:
            y=outer[p]
        else:
            heights=[v for t,g in old_planes if (v:=evaluate(*p,t,g)) is not None]
            assert heights and max(heights)-min(heights)<.0001,p
            y=f32(heights[0])
        low[p]=y
    terrain=[tuple((x,low.get((x,z),y),z) for x,y,z in f) for f in source]
    walls=[]
    for side,part in enumerate(lips):
        for a,b in part:
            ai=(a[0],f32(low[a]-foundation_depth_m),a[1]);bi=(b[0],f32(low[b]-foundation_depth_m),b[1])
            ao=(a[0],graded_y[a],a[1]);bo=(b[0],graded_y[b],b[1])
            for tri in ((ai,bi,bo),(ai,bo,ao)):
                if len(set(tri))==3:
                    walls.append((side,tri))
    observer_candidates=Counter()
    projected_terrain=[(list(f),polygon(from_xyz(f))) for f in terrain]
    for p in capture['physical_witnesses']:
        heights=[v for f,g in projected_terrain if (v:=evaluate(*p['xz'],f,g)) is not None]
        if heights:
            delta=abs(heights[0]-p['actual']['position'][1])
            observer_candidates['retained_witnesses']+=1
            observer_candidates['max_retained_y_mm']=max(observer_candidates['max_retained_y_mm'],delta*1000)
        else:observer_candidates['outside_retained_patch']+=1
    terrain_cross=[normal(f) for f in terrain]
    wall_checks=[(side,sum(x*x for x in normal(f))) for side,f in walls]
    failures=[(i,side,value) for i,(side,value) in enumerate(wall_checks) if value<=1e-8]
    return dict(scope='CLOSED_VERTICAL_RETURN_XYZ_PLAN_NO_COLLISION_RUN',
       marked_lip_edges=[len(p) for p in lips],shared_edges=len(shared), foundation_depth_m=foundation_depth_m,
       all_walls_projected_vertical=all(normal(f)[1]==0 for _,f in walls),
       wall_four_corners=[[list(a),low[a],graded_y[a]] for a in sorted(lip_vertices) if a in outer_edge_corners or a in outer],
       max_return_riser_mm=max((abs(graded_y[p]-low[p])*1000 for p in low),default=None),
       wall_triangles=len(walls),wall_native_cutoff_rejections=failures,
       maximum_retained_terrain_grade=max(math.hypot(x,z)/abs(y) for x,y,z in terrain_cross),
       accepted_graded_mouth_unchanged=True,sampled_frozen_native_observers=dict(observer_candidates), wall_xyz=[dict(side=i,xyz=f) for i,f in walls], retained_terrain_xyz=terrain)
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    for key in ('native','wide','mouth'): p.add_argument(key,type=Path)
    p.add_argument('--foundation-depth-m',type=float,default=0.)
    a=p.parse_args()
    print(json.dumps(run(*(json.loads(getattr(a,k).read_text()) for k in ('native','wide','mouth')),foundation_depth_m=a.foundation_depth_m),indent=2))
