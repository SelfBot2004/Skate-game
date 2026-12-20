"""Run Blender 3D Print Toolbox diagnostics on an isolated road mesh payload."""
import argparse
import hashlib
import json
from pathlib import Path
import stat
import sys
import tempfile
import zipfile
import bpy

SHA256="3e3121a8052d52ce1fe8fd13bc6431679018f0cf1cb51ac0224fc47073a8e12a"


def asset(source, group):
    lookup={}
    faces=[]
    for triangle in source[group]:
        faces.append([lookup.setdefault(tuple(p), len(lookup)) for p in triangle])
    mesh=bpy.data.meshes.new(group)
    mesh.from_pydata(list(lookup), [], faces)
    mesh.update()
    ob=bpy.data.objects.new(group, mesh)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active=ob
    ob.select_set(True)
    return ob


def report_mesh(ob, report):
    mesh=ob.data
    def snapshot():
        return ([tuple(v.co) for v in mesh.vertices],
                [tuple(p.vertices) for p in mesh.polygons])
    original=snapshot()
    values={}
    for name in ("print3d_check_degenerate","print3d_check_solid","print3d_check_intersect"):
        op=getattr(bpy.ops.mesh,name)
        if op()!={"FINISHED"}:
            raise ValueError(f"Blender extension check failed to run: {name}")
        values.update({item.name:int(item.value) for item in report.get()})
    counts={}
    for p in mesh.polygons:
        for e in p.edge_keys:
            k=tuple(sorted(e))
            counts[k]=counts.get(k,0)+1
    exterior=sum(n==1 for n in counts.values())
    assert original==snapshot(), "Diagnostic unexpectedly altered the mesh"
    assert values["Non-manifold Edges"]==exterior and all(n in (1,2) for n in counts.values())
    return dict(vertices=len(mesh.vertices),faces=len(mesh.polygons),
                expected_open_edges=exterior,plugin=values,mesh_unchanged=True)


def check(source, package):
    if hashlib.sha256(package.read_bytes()).hexdigest()!=SHA256:
        raise ValueError("Use the audited plugin archive")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    with tempfile.TemporaryDirectory(prefix="skate-print3d-") as scratch:
        p=Path(scratch)/"print3d_toolbox"
        p.mkdir()
        with zipfile.ZipFile(package) as z:
            infos=z.infolist()
            if len(infos)>250 or sum(i.file_size for i in infos)>20_000_000 or len({i.filename for i in infos})!=len(infos):
                raise ValueError("Invalid extension archive member limits")
            for i in infos:
                dest=(p/i.filename).resolve()
                if not dest.is_relative_to(p) or stat.S_ISLNK(i.external_attr>>16):
                    raise ValueError("Unsafe extension member")
            z.extractall(p)
        sys.path.insert(0,scratch)
        import print3d_toolbox as plugin
        from print3d_toolbox import report
        plugin.register()
        records={}
        for label in ("sidewalk","apron"):
            ob=asset(source,label)
            records[label]=report_mesh(ob,report)
            bpy.data.objects.remove(ob,do_unlink=True)
        plugin.unregister()
        sys.path.pop(0)
    return dict(scope="Blender authoring diagnostics only; no collision writes or auto repair",
                host=bpy.app.version_string,plugin_version="1.5.0",records=records)


if __name__=="__main__":
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("payload",type=Path)
    cli.add_argument("extension",type=Path)
    args=cli.parse_args(sys.argv[sys.argv.index("--")+1:])
    report=check(json.loads(args.payload.read_text()),args.extension)
    print("E05_PRINT3D "+json.dumps(report,sort_keys=True))
