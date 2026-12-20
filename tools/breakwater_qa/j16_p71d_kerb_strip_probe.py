"""Construct only the proven projected part of the J16 nontravel kerb."""
from fractions import Fraction
import json
from math import hypot

from j16_p71d_literal_half_face import QA, area, guards, get, nominal_prefix, packed, polygon
from j16_p71d_macro_owner_screen import f32
from j16_p71d_nontravel_curbbelt import plane_height, xz_point
from j16_p71d_positive_footway_emit import proposed
from j16_p71d_positive_partition import patch, point


def construct():
    native = json.loads((QA/'j16-p71d-native-macro-capture.json').read_text())
    source = json.loads((QA/'j16-p71d-native-source-capture.json').read_text())
    assert native['old_cap_valid']
    nominal = polygon([packed(p) for p in nominal_prefix(source).GetGeometryRef(0).GetPoints()][:-1])
    faces = {r['id']: list(map(tuple, r['world'])) for r in native['faces']}
    lower_plane = faces[5633]
    a, b = sorted(set(faces[5632]) & set(lower_plane))
    c = next(p for p in lower_plane if p not in (a, b))
    h = tuple(float((Fraction(x)+Fraction(y))/2) for x, y in zip(a, b))
    ahc = polygon([(x, z) for x, _, z in (a, h, c)])
    missing = nominal.Intersection(ahc)
    p71 = guards('E04', get('R7_2_Traffic_and_Detail_Register.json'))['P71-D']
    cap = polygon(native['old_cap_footprint_xz'])
    hard = patch([8.+.05*i for i in range(141)], -3, 3)
    belt = missing.Buffer(.15, 64).Intersection(ahc)

    def ring(i):
        s = 8.5+.05*i
        x, z = point(s, 3.0101)
        u, v = point(s, 3.16)
        return (x, f32(plane_height(x, z, lower_plane)), z), (u, f32(proposed(s,3.16)), v)

    def poly(*vertices):
        return polygon([(x,z) for x, _, z in vertices])

    rings = [ring(i) for i in range(27, 105)]
    tris, cells, grades = [], [], []
    rises = [top[1] - low[1] for low, top in rings]
    assert min(rises) > 0
    lower_error = max(abs(y-plane_height(x,z,lower_plane)) for (x,y,z), _ in rings)
    rail_grade = max(abs(a[side][1]-b[side][1])/hypot(a[side][0]-b[side][0],a[side][2]-b[side][2])
                     for a, b in zip(rings, rings[1:]) for side in (0, 1))
    for (al, au), (bl, bu) in zip(rings, rings[1:]):
        cells.append(poly(al, bl, bu, au))
        for a, b, c in ((al, au, bl), (au, bu, bl)):
            x, y, z = (b[k]-a[k] for k in range(3))
            p, q, r = (c[k]-a[k] for k in range(3))
            ny = z*p-x*r
            assert ny > 0
            grades.append(hypot(y*r-z*q, x*q-y*p)/ny)
            tris.append((a,b,c))
    cover = cells[0]
    for quad in cells[1:]:
        cover = cover.Union(quad)
    whole = cover.GetArea()
    assert cover.IsValid() and cover.GetGeometryName() == 'POLYGON' and len(tris) == 154
    # Compare projected union and cell area; explicitly verify all distinct cell intersections.
    assert abs(sum(c.GetArea() for c in cells)-whole) < 1e-12
    assert all(area(a.Intersection(b))==0 for i,a in enumerate(cells) for b in cells[:i])
    assert area(cover.Difference(ahc)) == area(cover.Difference(belt)) == 0
    assert all(area(cover.Intersection(g)) == 0 for g in (nominal, hard, cap))
    assert cover.Distance(p71) >= .40
    # The eased planned upper rail rather than the established-only upper profile.
    protected = p71.Buffer(.40,256)
    needed = []
    for i in range(920):
        s = 8.5+.00625*i
        x, z = point(s, 3.16)
        loc = xz_point(x,z)
        if missing.Intersects(loc):
            rise = abs(proposed(s,3.16)-plane_height(x,z,lower_plane))
            run = loc.Distance(protected)
            needed.append((rise/run, s, rise, run))
    gradient, station, rise, run = max(needed)
    return dict(status='PROJECTED_NONTRAVEL_ONLY_NATIVE_OWNERSHIP_STILL_HELD',
                stations_m=[9.85, 13.70], rail_offsets_m=[3.0101,3.16], triangles=len(tris),
                projected_area_m2=whole, current_terrain_beneath_m2=area(cover.Intersection(ahc)),
                minimum_rise_mm=min(rises)*1000, maximum_rise_mm=max(rises)*1000,
                maximum_triangle_grade_ratio=max(grades), maximum_longitudinal_rail_grade_ratio=rail_grade,
                lower_plane_f32_y_error_m=lower_error, p71_d_clearance_m=cover.Distance(p71),
                original_cap_clearance_m=cover.Distance(cap),
                sampled_eased_walk_bound=dict(ratio=gradient, station_m=station, rise_m=rise, run_m=run),
                paired_native_cut=False, installed=False, opened=False), tris


if __name__ == '__main__':
    print(json.dumps(construct()[0], indent=2))
