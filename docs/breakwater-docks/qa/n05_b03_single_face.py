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
    """Historical WKT mode preserved for rerunning the original evidence."""
    return _cdt(geometry, wkb_mode=False)


def cdt_wkb(geometry):
    """Use lossless WKB for exact projected apron and original-face boundaries."""
    return _cdt(geometry, wkb_mode=True)


def _cdt(geometry, *, wkb_mode):
    geos = c.CDLL(ctypes.util.find_library("geos_c"))
    ptr = c.c_void_p
    for name, args, result in (
        ("GEOS_init_r", [], ptr), ("GEOS_finish_r", [ptr], None),
        ("GEOSGeomFromWKT_r", [ptr, c.c_char_p], ptr),
        ("GEOSGeomToWKT_r", [ptr, ptr], ptr),
        ("GEOSGeomFromWKB_buf_r", [ptr, c.c_char_p, c.c_size_t], ptr),
        ("GEOSGeomToWKB_buf_r", [ptr, ptr, c.POINTER(c.c_size_t)], ptr),
        ("GEOSConstrainedDelaunayTriangulation_r", [ptr, ptr], ptr),
        ("GEOSGeom_destroy_r", [ptr, ptr], None), ("GEOSFree_r", [ptr, ptr], None),
    ):
        f = getattr(geos, name)
        f.argtypes, f.restype = args, result
    ctx = geos.GEOS_init_r()
    src = out = emitted = None
    try:
        if wkb_mode:
            data = bytes(geometry.ExportToWkb())
            src = geos.GEOSGeomFromWKB_buf_r(ctx, data, len(data))
        else:
            src = geos.GEOSGeomFromWKT_r(ctx, geometry.ExportToWkt().encode())
        out = geos.GEOSConstrainedDelaunayTriangulation_r(ctx, src) if src else None
        if wkb_mode:
            size = c.c_size_t()
            emitted = geos.GEOSGeomToWKB_buf_r(ctx, out, c.byref(size)) if out else None
        else:
            emitted = geos.GEOSGeomToWKT_r(ctx, out) if out else None
        if not emitted:
            raise ValueError("constrained triangulation failed")
        if wkb_mode:
            return ogr.CreateGeometryFromWkb(c.string_at(emitted, size.value))
        return ogr.CreateGeometryFromWkt(c.string_at(emitted).decode())
    finally:
        if emitted:
            geos.GEOSFree_r(ctx, emitted)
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


def run(plan, source, *, cutter=None, triangulate=cdt):
    if cutter is None:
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
              "distance_to_cutter_m": cutter.Distance(point(*p)), "old_faces":0, "retained_faces":0} for p in witnesses]
    changes = []
    retained = 0
    max_error = 0.
    max_symmetric_difference = 0.
    maximum_cut_leak = 0.
    checked_controls = set()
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
            mesh = triangulate(keep)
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
            tri_polys = ogr.Geometry(ogr.wkbMultiPolygon)
            for triangle in triangles:
                tri_polys.AddGeometry(poly([(x, z) for x, _, z in triangle]))
            union = tri_polys.UnionCascaded()
            error=abs(sum(tri_polys.GetGeometryRef(i).GetArea()
                          for i in range(tri_polys.GetGeometryCount()))-keep.GetArea())
            sym=union.SymDifference(keep).GetArea()
            leak=union.Intersection(cutter).GetArea()
            max_symmetric_difference=max(max_symmetric_difference, sym)
            maximum_cut_leak=max(maximum_cut_leak, leak)
            for i,(px,pz) in enumerate(plan.get("controls", [])):
                q=point(px,pz)
                if not face.Contains(q) or cutter.Distance(q)<1e-6:
                    continue
                if not union.Intersects(q):
                    raise ValueError(f"outside native witness lost in offline geometry: {px}, {pz}")
                checked_controls.add(i)
            if sym>1e-8 or leak>1e-8:
                raise ValueError(f"non-conforming geometry: symmetric difference {sym}, cutter leak {leak}")
            max_error=max(error,max_error)
            if error>1e-8:
                raise ValueError(f"non-conforming area {error}")
        changes.append({"face_index":row["face_index"],"new_faces":triangles})
    if not changes or not all(a["old_faces"]>=1 for a in audit):
        raise ValueError("missing source faces for exact witnesses")
    if audit[0]["in_cutter"] or audit[0]["retained_faces"]<1:
        raise ValueError(f"exterior source not retained: {audit}")
    if "interior_witness" not in source:
        if not audit[1]["in_cutter"] or audit[1]["retained_faces"]:
            raise ValueError(f"synthetic interior point not vacated: {audit}")
    elif audit[1]["in_cutter"] or not 0 < audit[1]["distance_to_cutter_m"] < 2e-6 or not audit[1]["retained_faces"]:
        raise ValueError(f"unexpected full-host residual relation to original cutter: {audit}")
    return {"scope":"offline_single_original_tile_no_native_mount","shape":source["shape"],
            "selected_faces":len(source["selected_faces"]), "tile_faces":source["tile_faces"],
            "unchanged_selected_faces":retained,"area_error_m2":max_error,
            "changes":changes,"witnesses":audit,
            "max_symmetric_difference_m2": max_symmetric_difference,
            "max_cut_leak_m2": maximum_cut_leak,
            "exterior_protected_controls_on_changed_faces": len(checked_controls)}

if __name__ == "__main__":
    with open(sys.argv[1]) as p, open(sys.argv[2]) as s:
        print(json.dumps(run(json.load(p),json.load(s)),indent=2))
