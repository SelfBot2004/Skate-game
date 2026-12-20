"""Offline true-diagonal two-pin change, anchored to exact V3 payload SHA."""
import base64,hashlib,json,math,sys,zlib
from pathlib import Path
from e05_pc18_k307_grade_coupon import gradient
from e05_pc18_k307_off_hold import macro
from next_road_spans import get,polygon,point
from w402_east_actual_macro_audit import from_xyz,from_xz,source_projection
from w402_east_macro_shared_pin_screen import f32
from w402_lower_extension_screen import context,union

Q=Path('docs/breakwater-docks/qa')
sha='d2cace22c9e676c42b75ec9ab4a0b898708cc28afcaf2da607b588815c97d730'
raw=Path(sys.argv[1]).read_bytes()
assert hashlib.sha256(raw).hexdigest()==sha
d=json.loads(raw)
grid=get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["grid"]
pin_evidence=json.loads((Q/'w402-east-macro-shared-pin-screen.json').read_text())
pins=[p for p in pin_evidence['new_exact_pins'] if all(sum(q)==-230. for q in p['source_edges_xz'][0])]
adj=json.loads(Path(sys.argv[2]).read_text())['pins']
assert [q['snapped_xz'] for q in pins]==[p['shared_exact_pin'] for p in adj]
def e(p):return p[0],p[2]
faces=[[tuple(f32(x) for x in p) for p in f] for f in d['candidate_faces']]
assert len(faces)==1401
oldpin=tuple(f32(x) for x in d['local_outside_macro_pin'])
x,z=pins[1]['snapped_xz']
newpin=(x,f32(macro(grid,x,z)),z)
owned_affected=[i for i,f in enumerate(faces) if oldpin in f]
assert len(owned_affected)==2
new_faces=[[newpin if p==oldpin else p for p in f] for f in faces]
near,far=[tuple(p) for p in adj[0]['adjacent_existing_rim_xyz2']]
edges=[(i,j) for i,f in enumerate(new_faces) for j in range(3)
       if {e(f[j]),e(f[(j+1)%3])}=={near,far}]
assert len(edges)==1,edges
i,j=edges[0]
a,b,c=[new_faces[i][(j+k)%3] for k in range(3)]
gx,gz=gradient(a,b,c)
x,z=pins[0]['snapped_xz']
northpin=(x,f32(a[1]+gx*(x-a[0])+gz*(z-a[2])),z)
new_faces[i:i+1]=[(a,northpin,c),(northpin,b,c)]
def metrics(faces):
    slopes=[math.hypot(*gradient(*f))*100 for f in faces]
    areas=[polygon([e(p) for p in f]).GetArea() for f in faces]
    return {"faces":len(faces),"worst_resultant_grade_pct":max(slopes),"smallest_projected_area_m2":min(areas)}
mesh=union([from_xyz(f) for f in new_faces])
old_mesh=union([from_xyz(f) for f in faces])
repair=source_projection(('SouthTie','SouthKerb'))
hard=source_projection(('Pavement',))
old=union([from_xz(p) for p in d['exact_macro_cut_triangles_xz']])
assert old.SymDifference(old_mesh.Difference(repair)).IsEmpty()
cut=mesh.Difference(repair)
extra=cut.Difference(old)
restore=old.Difference(cut)
*_, guards,land=context()
guards.pop('W402LowerFootway')
caps=json.loads((Q/'west-footway-native-footprints.json').read_text())["walk"]["W402LowerFootway"]["caps"]
c=json.loads((Q/'w402-east-original-macro-capture.json').read_text())
data=zlib.decompress(base64.b85decode(c['payload']))
assert hashlib.sha256(data).hexdigest()==c['sha256']
c=json.loads(data)
P=[point(r['actual']['position'][0:3:2]) for r in c['physical_witnesses'] if r['actual']]
report={"scope":"exact V3 two-pin candidate mouth offline only; no retained macro partition certified",
    "v3_payload_sha256":sha,"original_native_witnesses":len(P),"guard_count":len(guards),
    "before":metrics(faces),"after":metrics(new_faces),
    "old_pavement_overlap_m2":mesh.Intersection(hard).GetArea(),
    "old_repair_missing_m2":repair.Difference(mesh).GetArea(),
    "old_repair_coverage_disagreement_m2":mesh.Intersection(repair).SymmetricDifference(old_mesh.Intersection(repair)).GetArea(),
    "added_cut_m2":extra.GetArea(),"restored_cut_m2":restore.GetArea(),
    "added_areas_touch_other_guards":[k for k,g in guards.items() if extra.Intersects(g)],
    "exact_cap_clearances_m":[cut.Distance(polygon(g)) for g in caps],
    "on_land":land.Contains(cut),"min_deviation_to_native_witness_m":min(min(extra.Distance(p),restore.Distance(p)) for p in P),
    "pin_old_outer_xyz":oldpin,"pin_new_outer_xyz":newpin,"pin_new_far_xyz":northpin,
    "exact_affected_outer_face_indices":owned_affected,"north_split_old_face_index":i,
    "new_north_areas_m2":[polygon([e(p) for p in f]).GetArea() for f in new_faces[i:i+2]]}
assert len(P)==156 and len(guards)==1128
assert report["old_pavement_overlap_m2"]==report["old_repair_missing_m2"]==report["old_repair_coverage_disagreement_m2"]==0
assert not report["added_areas_touch_other_guards"] and report["on_land"]
assert min(report["exact_cap_clearances_m"])>=.40
assert report["after"]["worst_resultant_grade_pct"]<=5.3
assert report["after"]["smallest_projected_area_m2"]>=report["before"]["smallest_projected_area_m2"]
print(json.dumps(report,indent=2))
