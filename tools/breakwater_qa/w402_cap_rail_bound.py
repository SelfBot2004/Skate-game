"""Exact original W402 sleeve/toe separation and immutable cap-edge snap bound."""
import base64,hashlib,json,math,zlib
from fractions import Fraction
from pathlib import Path
from e05_pc18_k307_grade_coupon import gradient
from w402_east_actual_macro_audit import f32,from_xyz
from w402_lower_extension_screen import polygon,union

Q=Path("docs/breakwater-docks/qa")
d=json.loads((Q/"w402-east-original-macro-capture.json").read_text())
raw=zlib.decompress(base64.b85decode(d["payload"]))
assert hashlib.sha256(raw).hexdigest()==d["sha256"]
source=json.loads(raw)["baseline_macro_native_faces"]
w=json.loads((Q/"west-footway-native-footprints.json").read_text())["walk"]["W402LowerFootway"]
toe=union(w["cut"])
caps=[polygon(c) for c in w["caps"]]
faces=[]
for f in source:
    if f["native_face_index"] not in (19071,19072):continue
    xyz=[tuple(f32(x) for x in p) for p in f["xyz"]]
    p=from_xyz(xyz)
    shape=polygon(p)
    bounds=[]
    for a,b in zip(p,p[1:]+p[:1]):
        ux=(Fraction(b[0])-Fraction(a[0]))*32768
        uz=(Fraction(b[1])-Fraction(a[1]))*65536
        assert ux.denominator==uz.denominator==1
        n=math.gcd(int(ux),int(uz))
        assert n>0
        bounds.append({"lattice_steps_xz":[int(ux),int(uz)],"edge_length_m":math.dist(a,b),
                       "strict_interior_binary32_points":n-1})
    faces.append(dict(native_face_index=f["native_face_index"],xyz=xyz,
                      area_m2=shape.GetArea(),old_toe_overlap_m2=shape.Intersection(toe).GetArea(),
                      old_panel_overlap_m2=[shape.Intersection(c).GetArea() for c in caps],
                      physical_gradient_xy=gradient(*xyz),edges=bounds))
assert len(faces)==2
assert all(r["old_toe_overlap_m2"]==0. and r["old_panel_overlap_m2"][0]>0.
    and r["old_panel_overlap_m2"][1]==0. for r in faces)
assert sum(r["strict_interior_binary32_points"] for f in faces for r in f["edges"] if r["edge_length_m"]>.1)==0
print(json.dumps({"scope":"Exact original physical face XZ lattice and guard footprint only; no geometry modified.",
                  "conclusion":"Full two-face sleeve reaches the original south panel, not toe. No immutable long-edge interior binary32 pin to split the panel-bound sector; source planes differ. Preserve both old caps and old toe.",
                  "physical_faces":faces},indent=2,sort_keys=True))
