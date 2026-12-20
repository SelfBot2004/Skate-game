"""Synchronize horizontal inboard kerb anchors; never qualify a rounded Y as exact."""
import argparse
from copy import deepcopy
from fractions import Fraction as F
import json
from pathlib import Path

from osgeo import ogr
from e03_west_footprint import union
from n02_inboard_original_support import f32, height

# Packed original outer kerb nodes nearest the two old macro creases.
# Replacement XZ remain on the exact original macro edges, and inward.
ANCHORS = {
    (59.99967956542969, 142.6678924560547): ((60., 142.66786193847656), (18517, 18518)),
    (62.52699279785156, 142.47329711914062): ((62.52668762207031, 142.4733123779297), (18518, 18519)),
}
POSITIVE = "RightKerb"
BACK = "InboardKerbBack"

def footprint(faces):
    return union([[[x,z] for x,_,z in tri] for tri in faces])

def point(p):
    g=ogr.Geometry(ogr.wkbPoint)
    g.AddPoint_2D(*p)
    return g

def options(a,b,kerb):
    edge=sorted((v for v in a if v in b),key=lambda v:v[2])
    assert len(edge)==2
    A,B=[tuple(map(F,p)) for p in edge]
    # 140 <= z <= 145 is exactly the fixed float32 exponent-7 bin.
    assert F(128)<=A[2]<B[2]<F(256)
    r=[]
    candidates=0
    d=[v-u for u,v in zip(A,B)]
    for i in range(int(A[2]*65536),int(B[2]*65536)+1):
        z=F(i,65536)
        t=(z-A[2])/d[2]
        y=A[1]+t*d[1]
        candidates+=1
        if y.denominator&(y.denominator-1):continue
        x=A[0]+t*d[0]
        if F(f32(float(x)))!=x or F(f32(float(y)))!=y:continue
        r.append(([float(x),float(y),float(z)],kerb.Distance(point([float(x),float(z)]))))
    return r,candidates

def run(data,orig):
    source={n:[list(map(f32,p)) for p in tri] for n,*tri in orig["native_macro_faces"]}
    oldskin=footprint(data["parts"][POSITIVE])
    old=footprint(data["literal_band_cuts"])
    result=deepcopy(data)
    backing={}
    for tri in data["parts"][BACK]:
        for x,y,z in tri:
            p=(x,z)
            backing[p]=min(y,backing.get(p,y))
    info=[]
    for currently,(target,(a,b)) in ANCHORS.items():
        assert currently in backing
        yy=height(source[a],target)
        assert yy==height(source[b],target)
        opts,scanned=options(source[a],source[b],oldskin)
        inside=[row for row in opts if row[1]==0]
        info.append({"original_xz":currently,"new_inboard_xz":target,
            "exact_true_y":str(yy),"packed_y":f32(float(yy)),"packed_is_exact_original_plane":F(f32(float(yy)))==yy,
            "native_edges":[a,b],"all_edge_z_tested":scanned,"exact_xyz_edge_triples":len(opts),
            "exact_xyz_kerb_footprint_options":inside,
            "nearest_edge_triples":sorted(opts,key=lambda row:(sum((x-y)**2 for x,y in zip(row[0][::2],target)),row))[:4]})
    def update(tri,bottom):
        for v in tri:
            seen=tuple(v[::2])
            if seen not in ANCHORS:continue
            u,owners=ANCHORS[seen]
            # Do not confuse the design XZ with exact original-surface continuity.
            if bottom and v[1]==backing[seen]:v[1]=f32(float(height(source[owners[0]],u)))
            v[0],v[2]=u
    for name,faces in result["parts"].items():
        if name not in (POSITIVE,BACK):
            assert data["parts"][name]==faces
            continue
        for tri in faces:update(tri,name==BACK)
    for name in ("cuts","literal_band_cuts"):
        for tri in result[name]:update(tri,False)
    skin=footprint([t for name,faces in result["parts"].items() if name!=BACK for t in faces])
    proposal=footprint(result["literal_band_cuts"])
    delta={"subset_excess_m2":proposal.Difference(old).GetArea(),"released_m2":old.Difference(proposal).GetArea(),
        "new_cut_vs_skin_holes_m2":proposal.Difference(skin).GetArea(),"new_cut_vs_skin_excess_m2":skin.Difference(proposal).GetArea()}
    assert data["parts"]["Carriageway"]==result["parts"]["Carriageway"]
    return result,{"anchors":info,"delta":delta,"hard_carriageway_unchanged":True,
        "other_parts_unchanged":all(result["parts"][k]==v for k,v in data["parts"].items() if k not in (POSITIVE,BACK)),
        "literal_3d_weld_confirmed":False,"guards_and_native_mount_unchanged":True}

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("packed_base",type=Path);p.add_argument("original_mount_export",type=Path);p.add_argument("--dump",type=Path)
    a=p.parse_args()
    model,audit=run(json.loads(a.packed_base.read_text()),json.loads(a.original_mount_export.read_text()))
    if a.dump:a.dump.write_text(json.dumps(model,separators=(",",":")))
    print(json.dumps(audit,indent=2))
