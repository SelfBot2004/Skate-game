"""Float32 projected ownership checks for combined N04 isolated draft."""
import json
import struct

from n04_va_y04_s81_relocated_rim import QA
from n04_va_y04_mounted_cut_bound import area, polygon, union, xz


def f32(v):
    return tuple(struct.unpack("f",struct.pack("f",a))[0] for a in v)


def doc(suffix):
    return json.loads((QA/f"n04-va-y04-s81-{suffix}.json").read_text())


def from_index(data):
    return [[f32(data["vertices"][j]) for j in tri] for tri in data["triangles"]]


def run():
    lower=from_index(doc("lower-corner-native-pins"))
    upper=from_index(doc("upper-corner"))
    middle=next(v for v in doc("wider-lateral")["trials"] if v["rim_x"]==-80.65)
    rows=[(f32(a),f32(b)) for a,b in zip(middle["front"],middle["back"])
          if 221.14877319<=a[2]<=222.64646912]
    assert rows
    keep=[rows[0]]
    removed=[]
    for new in rows[1:]:
        if all(xz(a)==xz(b) for a,b in zip(keep[-1],new)):
            removed.append(max(abs(a[1]-b[1]) for a,b in zip(keep[-1],new)))
        else:
            keep.append(new)
    assert len(removed)==1 and removed[0]<=5e-8
    middle=[[a,b,c] if i==0 else [b,d,c] for (a,b),(c,d) in zip(keep,keep[1:]) for i in range(2)]
    cover=[]
    parts=[lower,middle,upper]
    for part in parts:
        tris=[polygon([xz(v) for v in f]) for f in part]
        assert all(t.Area()>0 for t in tris)
        cover.append(union(tris))
    combined=union(cover)
    assert combined.IsValid() and combined.GetGeometryName()=="POLYGON"
    assert combined.GetGeometryCount()==1,"unplanned internal hole"
    old=[doc(k)["native_triangles"] for k in ("wider-source-native","upper-return-native")]
    hard=union(polygon([xz(v) for v in f]) for data in old for k,fs in data.items()
               for f in fs if "Footway" in k)
    caps=union(polygon([xz(v) for v in f]) for data in old for k,fs in data.items()
               for f in fs if "TieInCaps" in k)
    intersections=[area(cover[i].Intersection(cover[j]))
                   for i,j in ((0,1),(0,2),(1,2))]
    assert all(v<1e-14 for v in intersections)
    return dict(scope="FLOAT32_DRAFT_COMBINATION_NOT_MOUNTED_HOST",credit_m=0,num_faces=list(map(len,parts)),
                areas_m2=[area(v) for v in cover],combined_area_m2=area(combined),
                internal_holes=combined.GetGeometryCount()-1,inter_draft_overlap_m2=intersections,
                hard_overlap_m2=area(combined.Intersection(hard)),
                cap_overlap_m2=area(combined.Intersection(caps)),
                packed_same_xz_rows=len(removed),
                packed_same_xz_max_height_delta_m=max(removed))


if __name__=="__main__":
    print(json.dumps(run(),indent=2))
