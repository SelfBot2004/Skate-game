"""Exact float32 combined plan overlap using the original protected terrain."""
from fractions import Fraction
import json
import struct

from n04_va_y04_s81_relocated_rim import QA


def ran(v):
    return Fraction(struct.unpack("f",struct.pack("f",v))[0])


def face(vertices):
    return [(ran(v[0]),ran(v[2])) for v in vertices]


def cross(a,b,c):
    return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])


def geom_area(poly):
    if len(poly)<3:
        return Fraction(0)
    return abs(sum(cross(poly[0],a,b) for a,b in zip(poly[1:],poly[2:])))/2


def cut(poly,tri):
    if cross(tri[0],tri[1],tri[2])<0:
        tri=tri[::-1]
    for a,b in zip(tri,tri[1:]+tri[:1]):
        out=[]
        if not poly:
            break
        prev=poly[-1]
        side=cross(a,b,prev)
        for at in poly:
            now=cross(a,b,at)
            if (side>=0)!=(now>=0):
                t=side/(side-now)
                out.append(tuple(u+t*(v-u) for u,v in zip(prev,at)))
            if now>=0: out.append(at)
            prev,side=at,now
        poly=out
    return poly


def rect(t):
    return (min(p[0] for p in t),max(p[0] for p in t),
            min(p[1] for p in t),max(p[1] for p in t))


def boxes(a,b):
    return all(min(a[i+1],b[i+1])-max(a[i],b[i])>0 for i in (0,2))


def run():
    prefix="n04-va-y04-s81-"
    parts=[json.loads((QA/(prefix+name+".json")).read_text())
           for name in ("lower-corner-native-pins","strict-middle","upper-corner")]
    old=[json.loads((QA/(prefix+k+".json")).read_text())["native_triangles"]
         for k in ("wider-source-native","upper-return-native")]
    def old_part(contains):
        unique={}
        for data in old:
            for k,fs in data.items():
                if contains in k:
                    for f in fs:
                        unique[tuple(tuple(v) for v in f)]=face(f)
        return list(unique.values())
    hard=old_part("Footway")
    caps=old_part("TieInCaps")
    part_faces=[[face([data["vertices"][j] for j in tri]) for tri in data["triangles"]] for data in parts]
    draft=[t for part in part_faces for t in part]
    assert all(geom_area(t)>0 for t in draft+hard+caps)
    by_owner={}
    for name,v in (("original_hard",hard),("original_cap",caps)):
        p=[(t,rect(t)) for t in v]
        n=0
        overlap=Fraction(0)
        for a in draft:
            at=rect(a)
            for b,bt in p:
                if boxes(at,bt):
                    n+=1
                    overlap+=geom_area(cut(a,b))
        by_owner[name]=dict(candidate_pairs=n,face_count=len(v),positive_overlap_m2=str(overlap))
        assert overlap==0
    witness=json.loads((QA/(prefix+"end-witness.json")).read_text())["voids"][0]
    q=tuple(Fraction(v) for v in witness["xz"])
    hit=[i for i,t in enumerate(part_faces[1])
         if all((v:=cross(t[j],t[(j+1)%3],q))*cross(*t)>0 for j in range(3))]
    assert len(hit)==1
    packed_xz=part_faces[1][hit[0]]
    y=[ran(parts[1]["vertices"][j][1]) for j in parts[1]["triangles"][hit[0]]]
    det=cross(*packed_xz)
    expected=sum(y[i]*cross(packed_xz[(i+1)%3],packed_xz[(i+2)%3],q)/det for i in range(3))
    return dict(old_void_xz=witness["xz"],new_middle_void_height_m=float(expected),
                new_middle_void_exact_height_m=str(expected),void_middle_source_index=hit[0],scope="STRICT_COMBINED_RATIONAL_F32_PROJECTION_ONLY",draft_faces=len(draft),owners=by_owner)


if __name__=="__main__":
    print(json.dumps(run(),indent=2))
