"""V4: source-exact once-per-original macro polygon subtraction, never a route opening."""
import argparse
import json
from pathlib import Path

from w402_east_actual_macro_audit import f32,from_xyz,from_xz
from w402_east_mouth_exact_cut import geos_triangulate
from w402_lower_extension_screen import polygon,union

WITNESS=(12.25,-4.756173)

def make_plane(xyz):
    a=xyz[0]
    for i in range(1,len(xyz)-1):
        x,y,z=(q-p for p,q in zip(a,xyz[i]))
        u,w,v=(q-p for p,q in zip(a,xyz[i+1]))
        cross=z*u-x*v
        if abs(cross)>1e-10:
            # Dot-plane: y-by-x and y-by-z, rooted at original f32 native sample.
            nx=y*v-z*w
            nz=x*w-y*u
            return a,nx/cross,nz/cross
    raise ValueError("No original native plane")

def emitter(captured,mouth):
    exact_cutter=union([from_xz(v) for v in mouth["exact_macro_cut_triangles_xz"]])
    cells=[];kept_polys=0;clipped_polys=0; source_before=[]; source_after=[]; collapsed=[]
    for entry in captured["exact_cells"]:
        old=entry["original_pre_east_output"]
        current=[]
        changed=False
        for face in old:
            flattened=from_xyz(face)
            remaining=polygon(flattened)
            if not remaining.IsValid():
                raise ValueError("Original cut emitted an invalid source polygon")
            if not remaining.Intersection(exact_cutter).GetArea()>0.:
                current.append(face)
                kept_polys+=1
                continue
            clipped_polys+=1
            changed=True
            source_before.append(flattened)
            p0,dx,dz=make_plane(face)
            pinned={coord:v for coord,v in zip(flattened,face)}
            result=remaining.Difference(exact_cutter)
            if not result.IsEmpty() and result.GetArea()>0.:
                def lift(x,z):
                    x,z=f32(x),f32(z)
                    if (x,z) in pinned:return pinned[(x,z)]
                    return [x,f32(p0[1]-dx*(x-p0[0])-dz*(z-p0[2])),z]
                for tri in geos_triangulate(result):
                    lifted=[lift(x,z) for x,z in tri]
                    proj=from_xyz(lifted)
                    if polygon(proj).GetArea()<=0.:
                        collapsed.append(dict(original_xz=tri, rounded_xz=proj,pre_rounding_area_m2=polygon(tri).GetArea()))
                        continue
                    def signed(r):
                        return sum(a[0]*b[1]-b[0]*a[1] for a,b in zip(r,r[1:]+r[:1]))
                    if signed(proj)*signed(flattened)<0.:
                        lifted.reverse()
                        proj.reverse()
                    current.append(lifted)
                    source_after.append(proj)
        if changed:
            cells.append(dict(cell=entry["cell"], original_base_input=entry["original_base_input"],
                              literal_original_outputs=old, once_only_new_outputs=current))
    original_faces=union(source_before)
    physical=union(source_after)
    required=original_faces.Difference(exact_cutter)
    missing=required.Difference(physical)
    extra=physical.Difference(required)
    # The fixture begins with the unchanged true old macro owner, not an arbitrary plane.
    anchor=next(row for row in captured["physical_witnesses"] if (row['s'],row['u'])==WITNESS)
    if not anchor["actual"]:
        raise ValueError("Original actual macro witness was not supported")
    audit=dict(scope="ORIGINAL_ATLAS_BINARY32_MACRO_CUT_ONLY",
        source_macro_faces_from_world=len(captured["baseline_macro_native_faces"]),
        changed_source_callbacks=len(cells),preserved_unaffected_source_polys=kept_polys,
        original_polys_clipped_once=clipped_polys,new_physical_fragments=len(source_after),
        required_remaining_area_m2=required.GetArea(),retained_area_m2=physical.GetArea(),
        missing_floor_area_m2=missing.GetArea(),unexpected_area_m2=extra.GetArea(),
        collapsed_binary32_fragments=collapsed,missing_floor_wkt=missing.ExportToWkt(),unexpected_area_wkt=extra.ExportToWkt(),
        genuine_original_miss_pose=anchor,strict_match=physical.SymDifference(required).IsEmpty())
    return dict(audit=audit,cells=cells,collars=captured["physical_witnesses"])

if __name__=="__main__":
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("pre_east_capture",type=Path)
    ap.add_argument("payload",type=Path)
    ap.add_argument("--emit",type=Path)
    args=ap.parse_args()
    r=emitter(json.loads(args.pre_east_capture.read_text()),json.loads(args.payload.read_text()))
    if args.emit:args.emit.write_text(json.dumps(r,separators=(",",":"))+"\n")
    print(json.dumps(r["audit"],indent=2))
    raise SystemExit(int(not r["audit"]["strict_match"]))
