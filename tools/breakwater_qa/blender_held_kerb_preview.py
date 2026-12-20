"""Blender Curve to Mesh authoring test, never export a collider."""
import itertools
import json
import math
import sys
from pathlib import Path
import bpy

p=Path(sys.argv[sys.argv.index("--")+1])
source=json.loads(p.read_text())
if "exact_s31_seam" in source:
    source={"pins":source["exact_s31_seam"],
            "old_fade_extent_s_m":source["old_fade_extent_s_m"],
            "fade_control":[row for row in source["sample_hard_minus_fade_mm"] if row[0]==32.25],
            "source_blob":"1f36704455e24ff2694eac443651b3c3f33c1567"}
bpy.ops.wm.read_factory_settings(use_empty=True)
s0,s1=source["old_fade_extent_s_m"]
length=s1-s0
base=source["pins"]["0.0"]
pins=sorted((float(u),v) for u,v in source["pins"].items() if 3.49<float(u)<5.5)
# Use measured XZ length for the profile itself, not metadata on curve radii.
left=[pins[-1][1][i]-pins[0][1][i] for i in (0,2)]
width=math.hypot(*left)
ux,uz=(q/width for q in left)
profile=[((pt[0]-base[0])*ux+(pt[2]-base[2])*uz,pt[1]-base[1]) for _,pt in pins]
curve=bpy.data.curves.new("Exact measured open profile","CURVE")
curve.dimensions='3D'
spline=curve.splines.new('POLY')
spline.points.add(len(profile)-1)
for bp,p in zip(spline.points,profile):bp.co=(*p,0.,1.)
po=bpy.data.objects.new("Read-only survey pins",curve)
bpy.context.scene.collection.objects.link(po)
mesh=bpy.data.meshes.new("No existing scene input")
obj=bpy.data.objects.new("Visual-only kerb test",mesh)
bpy.context.scene.collection.objects.link(obj)
group=bpy.data.node_groups.new("Local measured profile to mesh","GeometryNodeTree")
group.interface.new_socket(name="Geometry",in_out="OUTPUT",socket_type="NodeSocketGeometry")
line=group.nodes.new("GeometryNodeCurvePrimitiveLine")
line.inputs["Start"].default_value=(0,0,0)
line.inputs["End"].default_value=(0,0,length)
info=group.nodes.new("GeometryNodeObjectInfo")
info.inputs["Object"].default_value=po
sweep=group.nodes.new("GeometryNodeCurveToMesh")
out=group.nodes.new("NodeGroupOutput")
group.links.new(info.outputs["Geometry"],sweep.inputs["Profile Curve"])
group.links.new(line.outputs["Curve"],sweep.inputs["Curve"])
group.links.new(sweep.outputs["Mesh"],out.inputs["Geometry"])
mod=obj.modifiers.new("Native procedural section","NODES")
mod.node_group=group
deps=bpy.context.evaluated_depsgraph_get()
bpy.context.view_layer.update()
evaluated=obj.evaluated_get(deps)
m=evaluated.to_mesh()
rows=sorted([tuple(v.co) for v in m.vertices],key=lambda p:p[2])
expected_rows=[rows[:len(profile)],rows[len(profile):]]
assert len(rows)==2*len(profile) and len(m.polygons)==len(profile)-1
# Compare both endpoint rings after a single fixed axis convention (no scaling,
# translation or per-end fit; Blender's internal curve frame can rotate XY).
# Compute direct nearest ring residual in unscaled world metres.
scores=[]
for perm in ((0,1),(1,0)):
    for signs in itertools.product((-1,1),repeat=2):
        worst=0.
        for s,ring in zip((0.,length),expected_rows):
            mapped=[(v[perm[0]]*signs[0],v[perm[1]]*signs[1],v[2]) for v in ring]
            worst=max(worst,max(min(math.dist((a,b,s),r) for r in mapped) for a,b in profile))
        scores.append((worst,perm,signs))
err,perm,signs=min(scores)
assert err<1e-5
assert abs((pins[1][1][1]-pins[0][1][1])-.12)<1e-6
end_changes=[abs(x[2]) for x in source["fade_control"] if 3.49<x[1]<5.5]
assert max(end_changes)>90.
result={"scope":"one source-matched Blender visual strip on a synthetic straight 1.25m baseline. Cannot substitute for actual end fade, map survey, or native collision.",
 "blender":bpy.app.version_string,"source_fixture_blob_sha":source["source_blob"],
 "source_station":s0,"synthetic_run_m":length,"profile_width_m":width,
 "source_rise_m":pins[1][1][1]-pins[0][1][1],
 "gn_output_vertices":len(rows),"gn_output_quad_faces":len(m.polygons),
 "fixed_profile_axis_map":dict(order=perm,sign=signs),"endpoint_ring_max_error_mm":err*1000.,
 "negative_actual_fade_change_max_mm":max(end_changes),
 "map_collision_or_survey_modified":False}
print("SKATELAB_GN_HELD "+json.dumps(result,sort_keys=True))
evaluated.to_mesh_clear()
