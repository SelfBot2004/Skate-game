"""Check physical W402 emitted exterior cut against the exact float32 mouth buffer."""
import argparse
import json
import struct
from pathlib import Path
from w402_east_mouth_grade import SOURCE
from w402_lower_extension_screen import union

def f32(n):
    return struct.unpack("f",struct.pack("f",n))[0]

def from_xyz(pts):
    return [(f32(p[0]),f32(p[2])) for p in pts]

def from_xz(pts):
    return [(f32(p[0]),f32(p[1])) for p in pts]

def source_projection(keys):
    source=json.loads(SOURCE.read_text())["triangles"]
    return union([from_xyz([p["xyz"] for p in f["v"]]) for k in keys for f in source[k]])

def replay(native,model):
    actual=union([from_xz(q) for q in native["actual_outside_macro_cut_quads"]])
    retained=source_projection(("Pavement",))
    replaced=source_projection(("SouthKerb","SouthTie"))
    floor=union([from_xyz(f) for f in model["candidate_faces"]])
    required=floor.Difference(replaced)
    uncut=required.Difference(actual)
    overcut=actual.Difference(required)
    return dict(emitted_polygons=len(native["actual_outside_macro_cut_quads"]),
                emitted_vertices_by_polygon=[len(q) for q in native["actual_outside_macro_cut_quads"]],
                actual_cut_area_m2=actual.GetArea(),required_macro_area_m2=required.GetArea(),
                protected_hard_overlap_m2=actual.Intersection(retained).GetArea(),
                actual_cut_intersects_replaced_old_w402_m2=actual.Intersection(replaced).GetArea(),
                unexcised_required_macro_area_m2=uncut.GetArea(),cut_outside_required_macro_m2=overcut.GetArea(),
                unexcised_required_macro_wkt=uncut.ExportToWkt(),cut_outside_required_macro_wkt=overcut.ExportToWkt(),
                strict_match=actual.SymDifference(required).IsEmpty() and
                actual.Boundary().Difference(required.Boundary()).IsEmpty() and
                required.Boundary().Difference(actual.Boundary()).IsEmpty())

if __name__=="__main__":
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("native",type=Path)
    ap.add_argument("payload",type=Path)
    args=ap.parse_args()
    n=json.loads(args.native.read_text())
    report=replay(n.get("combined_held",n),json.loads(args.payload.read_text()))
    print(json.dumps(report,indent=2))
    raise SystemExit(int(not report["strict_match"]))
