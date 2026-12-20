"""Exact geometric endpoints of the original lower macro T-junction crack."""
from fractions import Fraction
import json
import struct

from n04_va_y04_s81_hard_rim import height, ogr, geometry
from n04_va_y04_s81_relocated_rim import QA
from n04_va_y04_mounted_cut_bound import area, polygon, union, xz


def packed(v):
    return Fraction(struct.unpack("f",struct.pack("f",v))[0])


def run():
    original=json.loads((QA/"n04-va-y04-s81-wider-source-native.json").read_text())
    assert not original["failures"] and (original["locked_gate_native_hits"],
           original["original_held_panel_native_hits"])==(10,12)
    source=original["native_triangles"]
    faces=source["MacroFormationCollision"]
    a=faces[18][1]
    b=faces[19][2]
    t=faces[19][1]
    assert faces[18][2]==t and faces[20][0]==b and faces[20][1]==a
    aa,bb,tt=[tuple(packed(x) for x in xz(p)) for p in (a,b,t)]
    det=(bb[0]-aa[0])*(tt[1]-aa[1])-(bb[1]-aa[1])*(tt[0]-aa[0])
    assert det>0
    whole=polygon([xz(a),xz(t),xz(b)])
    window=polygon([(-80.95,218.9),(-79.25,218.9),(-79.25,223.15),(-80.95,223.15)])
    inside=whole.Intersection(window)
    coverage=union(g for fs in source.values() for tri in fs
                   if area(g:=polygon([xz(p) for p in tri]))>1e-10)
    x=f32_x=float(packed(-80.65))
    vertical=geometry(ogr.wkbLineString,[(x,220.),(x,220.4)])
    local=vertical.Intersection(whole)
    assert local.GetGeometryName()=="LINESTRING" and local.GetPointCount()==2
    lo,hi=sorted(local.GetPoint_2D(i)[1] for i in range(2))
    # A f32 discretization witness, not a substitute for ownership proof.
    width_bits=struct.unpack("I",struct.pack("f",lo))[0]
    nearby=[struct.unpack("f",struct.pack("I",width_bits+i))[0] for i in range(-1,3)]
    return dict(scope="ORIGINAL_T_JUNCTION_LOCAL_SOURCE_ONLY",credit_m=0,face_numbers=[18,19,20],
                original_shared_a_xyz=a,original_shared_b_xyz=b,t_vertex_xyz=t,
                exact_whole_triangle_area_m2=str(det/2),whole_triangle_area_m2=float(det/2),
                whole_known_here_as_gap_m2=area(inside.Difference(coverage)),
                whole_beyond_capture_coverage_unknown_m2=area(whole.Difference(window)),
                original_face20_plane_delta_at_t_m=t[1]-height(faces[20],xz(t)),
                local_probe_x_binary32=f32_x,local_open_z=[lo,hi],local_width_m=hi-lo,
                representable_open_rim_z=[v for v in nearby if lo<v<hi],
                nearest_representable_z=nearby)


if __name__=="__main__":
    print(json.dumps(run(),indent=2))
