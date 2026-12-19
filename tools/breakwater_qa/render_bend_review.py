"""Render native geometry offline with Blender; no simulated connections added."""
import bpy
from collections import defaultdict
import json
from mathutils import Vector
from pathlib import Path
import math
import sys

source, out = (Path(x) for x in sys.argv[sys.argv.index("--")+1:])
bpy.ops.wm.read_factory_settings(use_empty=True)
grid=defaultdict(lambda: ([],[]))
for row in source.read_text().splitlines():
    r=json.loads(row)
    verts, faces=grid[r["rgba"]]
    offset=len(verts)
    verts.extend((x,-z,y) for x,y,z in r["v"])
    ix=r["ix"]
    faces.extend((offset+ix[i+2],offset+ix[i+1],offset+ix[i]) for i in range(0,len(ix),3))

def linear(s):
    s/=255
    return s/12.92 if s<.04045 else ((s+.055)/1.055)**2.4
for rgb,(verts,faces) in grid.items():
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
shot("top",(-221,-163,50),45,(1390,925))
shot("detail",(-248,-207,39),45,(1390,720),(-220,-162,.85))
