"""Offline, one subtraction per original B03 source face; no runtime changes."""
import ctypes as c
import ctypes.util
import json
import sys

from osgeo import ogr


def poly(points):
    ring = ogr.Geometry(ogr.wkbLinearRing)
    for x, z in [*points, points[0]]:
        ring.AddPoint_2D(x, z)
    geometry = ogr.Geometry(ogr.wkbPolygon)
    geometry.AddGeometry(ring)
    return geometry


def cdt(geometry):
    """Use GEOS constrained triangulation, including holes, via its WKT API."""
    geos = c.CDLL(ctypes.util.find_library("geos_c"))
    ptr = c.c_void_p
    for name, args, result in (
        ("GEOS_init_r", [], ptr), ("GEOS_finish_r", [ptr], None),
        ("GEOSGeomFromWKT_r", [ptr, c.c_char_p], ptr),
        ("GEOSConstrainedDelaunayTriangulation_r", [ptr, ptr], ptr),
        ("GEOSGeomToWKT_r", [ptr, ptr], ptr),
        ("GEOSGeom_destroy_r", [ptr, ptr], None), ("GEOSFree_r", [ptr, ptr], None),
    ):
        f = getattr(geos, name)
        f.argtypes, f.restype = args, result
    ctx = geos.GEOS_init_r()
    src = out = wkt = None
    try:
        src = geos.GEOSGeomFromWKT_r(ctx, geometry.ExportToWkt().encode())
        out = geos.GEOSConstrainedDelaunayTriangulation_r(ctx, src) if src else None
        wkt = geos.GEOSGeomToWKT_r(ctx, out) if out else None
        if not wkt:
            raise ValueError("constrained triangulation failed")
        return ogr.CreateGeometryFromWkt(c.string_at(wkt).decode())
    finally:
        if wkt:
            geos.GEOSFree_r(ctx, wkt)
        for item in (src, out):
            if item:
                geos.GEOSGeom_destroy_r(ctx, item)
        geos.GEOS_finish_r(ctx)


def lift(vertices, x, z):
    (x0, y0, z0), (x1, y1, z1), (x2, y2, z2) = vertices
    det = (x1-x0)*(z2-z0)-(x2-x0)*(z1-z0)
    u = ((x-x0)*(z2-z0)-(z-z0)*(x2-x0))/det
    v = ((z-z0)*(x1-x0)-(x-x0)*(z1-z0))/det
    return [x, y0+u*(y1-y0)+v*(y2-y0), z]


def run(plan, source):
    cells = ogr.Geometry(ogr.wkbMultiPolygon)
    for slab in plan["slabs"]:
        cells.AddGeometry(poly([(x, z) for x, _, z in slab]))
    cutter = cells.UnionCascaded()
    if not cutter or not cutter.IsValid():
        raise ValueError("invalid cutter union")
    witnesses = [(-195.991169912303,-37.3719237212998), (-195.027603149414,-36.3965911865234)]
    def point(x,z):
        g=ogr.Geometry(ogr.wkbPoint)
        g.AddPoint_2D(x,z)
        return g
    audit = [{"xz": list(p), "in_cutter": cutter.Contains(point(*p)),
              "old_faces":0, "retained_faces":0} for p in witnesses]
    changes = []
    retained = 0
    max_error = 0.
    for row in source["selected_faces"]:
        vs = row["vertices"]
        xy = [(x,z) for x,_,z in vs]
        face = poly(xy)
        # Count witnesses only on actual old triangles, not their bounds.
        hits = [face.Intersects(point(*p)) for p in witnesses]
        for hit,a in zip(hits,audit):
            a["old_faces"] += int(hit)
        if not face.Intersects(cutter) or face.Intersection(cutter).GetArea() <= 1e-12:
            retained += 1
            for hit,a in zip(hits,audit):
                a["retained_faces"] += int(hit)
            continue
        keep = face.Difference(cutter)
        triangles = []
        if not keep.IsEmpty() and keep.GetArea()>0:
            for hit,p,a in zip(hits,witnesses,audit):
                a["retained_faces"] += int(hit and keep.Intersects(point(*p)))
            mesh = cdt(keep)
            for i in range(mesh.GetGeometryCount()):
                tri = mesh.GetGeometryRef(i).GetGeometryRef(0)
                coords = [tri.GetPoint(j)[:2] for j in range(tri.GetPointCount()-1)]
                if len(coords)!=3:
                    raise ValueError("non-triangle output")
                def winding(a,b,c):
                    return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
                if winding(*coords)*winding(*xy)<0:
                    coords.reverse()
                triangles.append([lift(vs,*p) for p in coords])
            error=abs(sum(poly([(x,z) for x,_,z in t]).GetArea() for t in triangles)-keep.GetArea())
            max_error=max(error,max_error)
            if error>1e-8:
                raise ValueError(f"non-conforming area {error}")
        changes.append({"face_index":row["face_index"],"new_faces":triangles})
    if not changes or not all(a["old_faces"]>=1 for a in audit):
        raise ValueError("missing source faces for exact witnesses")
    if audit[0]["in_cutter"] or audit[0]["retained_faces"]<1 or not audit[1]["in_cutter"] or audit[1]["retained_faces"]!=0:
        raise ValueError(f"unexpected witness ownership: {audit}")
    return {"scope":"offline_single_original_tile_no_native_mount","shape":source["shape"],
            "selected_faces":len(source["selected_faces"]), "tile_faces":source["tile_faces"],
            "unchanged_selected_faces":retained,"area_error_m2":max_error,
            "changes":changes,"witnesses":audit}

if __name__ == "__main__":
    with open(sys.argv[1]) as p, open(sys.argv[2]) as s:
        print(json.dumps(run(json.load(p),json.load(s)),indent=2))
