"""Render native geometry offline with Blender; no simulated connections added."""
import bpy
from collections import defaultdict
import json
from mathutils import Vector
from pathlib import Path
import math
import sys

source, cams, out = (Path(x) for x in sys.argv[sys.argv.index("--")+1:])
bpy.ops.wm.read_factory_settings(use_empty=True)
grid=defaultdict(lambda: ([],[],[]))
for row in source.read_text().splitlines():
    r=json.loads(row)
    verts, faces,uv=grid[(r["rgba"],r.get("base_image"))]
    offset=len(verts)
    verts.extend((x,-z,y) for x,y,z in r["v"])
    uv.extend(r.get("uv",[(0.,0.)]*len(r["v"])))
    ix=r["ix"]
    faces.extend((offset+ix[i+2],offset+ix[i+1],offset+ix[i]) for i in range(0,len(ix),3))

def linear(s):
    s/=255
    return s/12.92 if s<.04045 else ((s+.055)/1.055)**2.4
for (rgb,texture),(verts,faces,uv) in grid.items():
    mesh=bpy.data.meshes.new("native faces")
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    obj=bpy.data.objects.new("Godot mesh group "+rgb,mesh)
    bpy.context.collection.objects.link(obj)
    mat=bpy.data.materials.new(rgb)
    mat.use_nodes=True
    bs=mat.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value=tuple(linear(int(rgb[i:i+2],16)) for i in (0,2,4))+(1.0,)
    bs.inputs["Roughness"].default_value=.85
    if texture:
        layer=mesh.uv_layers.new(name="UVMap")
        for loop in mesh.loops:
            layer.data[loop.index].uv=uv[loop.vertex_index]
        nodes=mat.node_tree.nodes
        path=source.parent/texture
        art=nodes.new("ShaderNodeTexImage")
        art.image=bpy.data.images.load(str(path),check_existing=True)
        multiply=nodes.new("ShaderNodeMixRGB")
        multiply.blend_type="MULTIPLY"
        multiply.inputs[0].default_value=1.0
        multiply.inputs[2].default_value=bs.inputs["Base Color"].default_value
        mat.node_tree.links.new(art.outputs[0],multiply.inputs[1])
        mat.node_tree.links.new(multiply.outputs[0],bs.inputs["Base Color"])
    mesh.materials.append(mat)
sc=bpy.context.scene
sc.world=bpy.data.worlds.new("Review sky")
sc.world.use_nodes=True
sc.world.node_tree.nodes["Background"].inputs[0].default_value=(.65,.72,.82,1)
sc.world.node_tree.nodes["Background"].inputs[1].default_value=.75
lightdata=bpy.data.lights.new("Survey sun","SUN")
lightdata.energy=2.65
lightdata.angle=.035
light=bpy.data.objects.new(lightdata.name,lightdata)
bpy.context.collection.objects.link(light)
light.rotation_euler=(math.radians(36),math.radians(-32),math.radians(8))
camera=bpy.data.cameras.new("Survey review")
camera.type="ORTHO"
camera.clip_end=1800
cam=bpy.data.objects.new(camera.name,camera)
bpy.context.collection.objects.link(cam)
sc.camera=cam
sc.render.engine="CYCLES"
sc.cycles.device="CPU"
sc.cycles.samples=14
sc.cycles.use_denoising=False
sc.render.image_settings.file_format="PNG"
sc.render.image_settings.color_mode="RGBA"
sc.render.film_transparent=True
sc.render.resolution_percentage=100
sc.render.threads_mode="FIXED"
sc.render.threads=4

def shot(name,loc,scale,res,target=None):
    cam.location=loc
    cam.rotation_euler=(0,0,0) if target is None else (Vector(target)-Vector(loc)).to_track_quat("-Z","Y").to_euler()
    camera.ortho_scale=scale
    sc.render.resolution_x,sc.render.resolution_y=res
    sc.render.filepath=str(out/f"{name}.png")
    bpy.ops.render.render(write_still=True)

for r in json.loads(cams.read_text()):
    # JSON contains Godot world coordinates; model space in Blender uses
    # the same right-handed rotation as the exported mesh vertices.
    at = (r["eye"][0],-r["eye"][2],r["eye"][1])
    look = None if "look" not in r else (r["look"][0],-r["look"][2],r["look"][1])
    shot(r["name"],at,r["width"],tuple(r["resolution"]),look)
