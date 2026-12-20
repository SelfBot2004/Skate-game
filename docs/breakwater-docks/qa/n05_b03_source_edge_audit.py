"""Trace retained B03 native rays back to original and replacement source planes."""
import json
import math
import os
from pathlib import Path
import subprocess
import sys
from n05_b03_apron_support_audit import f32, point, poly, xz

here = Path(__file__).resolve().parent

def normal(face):
    a,b,c = face
    u,v = [[p[i]-a[i] for i in range(3)] for p in (b,c)]
    n = [u[(i+1)%3]*v[(i+2)%3]-u[(i+2)%3]*v[(i+1)%3] for i in range(3)]
    length = math.hypot(*n)
    if not length:
        return None
    return [x/length*(1 if n[1]>=0 else -1) for x in n]

def picks(faces, px, pz, native):
    q = point(px,pz)
    result=[]
    for index, face, shape in faces:
        if not shape.Intersects(q):
            continue
        n=normal(face)
        if not n or not n[1]:
            continue
        a=face[0]
        y=a[1]-(n[0]*(px-a[0])+n[2]*(pz-a[2]))/n[1]
        delta=max(abs(n[i]-native[2+i]) for i in range(3))
        result.append([index,shape.Boundary().Distance(q),delta,y])
    return sorted(result,key=lambda row:(row[2],row[0]))

def main():
    env={**os.environ,"PYTHONDONTWRITEBYTECODE":"1"}
    source=here/"n05-b03-full-source-export.json"
    raw=json.loads(source.read_text())
    replay=json.loads((here/"n05-b03-full-source-replay-native.json").read_text())
    # Keep the expensive 9,172-probe planner unchanged; feed it the exact source export.
    plan=subprocess.check_output([sys.executable,str(here/"plan_n05_b03_curved_apron.py")],env=env)
    import tempfile
    with tempfile.NamedTemporaryFile() as t:
        t.write(plan)
        t.flush()
        repl=json.loads(subprocess.check_output([sys.executable,str(here/"n05_b03_full_source_plan.py"),t.name,str(source)],env=env))
    changes={(x["tile"],x["face_index"]):x["new_faces"] for x in repl["changes"]}
    before=[]; after=[]
    rounded_degenerate=0
    for r in raw:
        tri=r["vertices"]
        idx=r["face_index"]
        shape=poly(list(map(xz,tri)))
        before.append((idx,tri,shape))
        for face in changes.get((r["tile"],idx),[tri]):
            rounded=[[f32(v) for v in p] for p in face]
            footprint=poly(list(map(xz,rounded)))
            if not footprint.GetArea():
                rounded_degenerate+=1
                continue
            after.append((idx,rounded,footprint))
    results=[]
    for p, old, new in replay["exterior_errors"]+replay["witness_errors"]:
        x,z=map(f32,p)
        rows=[]
        for d in (-.002,0.,.002):
            xo=f32(x+d)
            rows.append(dict(x=xo,dx=d,original=picks(before,xo,z,old),candidate=picks(after,xo,z,new)))
        results.append(dict(point=[x,z],delta_n=[new[i]-old[i] for i in range(2,5)],delta_y_m=new[1]-old[1],bilateral=rows))
    print(json.dumps(dict(scope="offline_face_planes_not_native",rounded_degenerate=rounded_degenerate,source_faces=len(raw),results=results),separators=(",",":")))

if __name__=="__main__":
    main()
