"""Plan-view J17 design screen. No terrain, kerb or open-route approval."""
import argparse
import json
import math
from j17_preflight import authored_at, get, at, project, line, polygon


def strip(stations, bounds, half_width, north=None):
    """Full width with flat end sections at the source hold boundaries."""
    a, b = bounds
    p, q = at(stations, a)[:2], at(stations, b)[:2]
    points = [p] + [tuple(row[1:3]) for row in stations if a < row[0] < b] + [q]
    if north:
        # Last two metres only: blend the surveyed straight profile into
        # the stock Hermite X/Z profile without changing the hold chainage.
        start = b - 2.
        chain = sorted({a, b, start, *(r[0] for r in stations if a < r[0] < b),
                        *(start + i*.05 for i in range(1,40))})
        points = []
        for station in chain:
            old = at(stations, station)[:2]
            new = authored_at(north["profile"], station)[0] if station > start else old
            f = max(0., (station-start)/2.)
            f = f*f*(3-2*f)
            points.append(tuple(x+f*(y-x) for x,y in zip(old,new)))
        q = tuple(north["xz"])
        points[-1] = q
        # Extend the line along the mandatory final tangent before buffering,
        # then clip. Buffering a skew final chord and clipping can lose one
        # corner of the specified full-width terminal section.
        out = tuple(x-d*(half_width+1.) for x,d in zip(q,north["inward_xz"]))
        result = line([*points,out]).Buffer(half_width, 48)
    else:
        result = line(points).Buffer(half_width, 16)
    # Clip circular caps by endpoint tangent planes; retain GEOS's
    # valid round join at the surveyed bend, not a crossed offset strip.
    for origin, inward in [(p, points[1]), (q, points[-2])]:
        if north and origin == q:
            dx, dz = north["inward_xz"]
        else:
            dx, dz = inward[0] - origin[0], inward[1] - origin[1]
        mag = math.hypot(dx, dz)
        ux, uz = dx / mag, dz / mag
        span = 100.
        keep = polygon([(origin[0] + a*ux - b*uz, origin[1] + a*uz + b*ux)
                        for a, b in [(0., -span), (span, -span), (span, span), (0., span)]])
        result = result.Intersection(keep)
    if not result.IsValid():
        raise ValueError("Invalid strip at source hold")
    return result


def authored_north_portal(terrain, overlay, station):
    profiles = [*terrain['road_profiles'], *overlay['terrain_profile_overrides']]
    rows = [x['stations_m_x_z_y'] for x in profiles if x['id']=='E02'][-1]
    p,y = authored_at(rows, station)
    a,_ = authored_at(rows, station-.12)
    b,_ = authored_at(rows, station+.12)
    inward = tuple((x-z)/math.dist(a,b) for x,z in zip(a,b))
    return {"profile":rows, "xz":p, "inward_xz":inward, "datum_y_m":y}


def screen(align_north=False):
    traffic = get('R7_2_Traffic_and_Detail_Register.json')
    terrain = get('Breakwater_Docks_R7_1_Terrain_and_Levels.json')
    plan = get('Breakwater_Docks_Masterplan_R7_1.json')
    overlay = get('R7_4_Integration_and_Stunt_Register.json')
    node = next(x for x in traffic['junctions'] if x['id'] == 'J17')
    assert set(node['roads']) == {'E02', 'E03'}
    cores, works, arms = [], [], {}
    for road in node['roads']:
        r = next(x for x in traffic['roads'] if x['road'] == road)
        st = next(x for x in terrain['road_profiles'] if x['id'] == road)['stations_m_x_z_y']
        _, s, y = project(st, node['point_xz'])
        hold = next((x['from_m'], x['to_m']) for x in r['sections']
                    if x['type'] == 'hold' and x['from_m'] <= s <= x['to_m'] + .001)
        half = r['width_m'] * .5
        north = authored_north_portal(terrain, overlay, hold[1]) if align_north and road == 'E02' else None
        cores.append(strip(st, hold, half, north))
        works.append(strip(st, hold, half + 2.61, north))
        arms[road] = {'junction_chainage_m': round(s, 3), 'survey_y_m': round(y, 4),
                      'hold_m': hold, 'width_m': r['width_m']}
    core, work = cores[0].Union(cores[1]), works[0].Union(works[1])
    assert core.IsValid() and work.IsValid()
    assert core.GetGeometryName() == 'POLYGON' and work.GetGeometryName() == 'POLYGON'
    assert core.Difference(work).GetArea() < 1e-6

    reserves = {}
    for id in ('ACC-B22', 'W6-B22'):
        x = next(x for x in plan['items'] if x['id'] == id)
        reserves[id] = line(x['points']).Buffer(x['width'] * .5 + .25)
    rt = next(x for x in overlay['ground_stunt_assembly_register'] if x['id'] == 'RT15')
    reserves['RT15-filled'] = polygon(rt['envelope_polygon_xz']).Buffer(.25)
    # 0.25m is an analysis buffer, not an approved path or setback standard.
    reserves['RT15-access'] = line(rt['access_link_xz']).Buffer(.25)
    b = next(x for x in plan['items'] if x['id'] == 'B22')['bounds']
    reserves['B22'] = polygon([(b[0], b[1]), (b[2], b[1]), (b[2], b[3]), (b[0], b[3])])
    blocked = []
    data = {}
    clipped = work.Clone()
    for id, reserve in reserves.items():
        overlap = core.Intersection(reserve).GetArea()
        if overlap > 1e-6:
            blocked.append(id)
        data[id] = {'core_clearance_m': round(core.Distance(reserve), 5),
                    'core_overlap_m2': round(overlap, 5),
                    'nominal_works_overlap_m2': round(work.Intersection(reserve).GetArea(), 5)}
        clipped = clipped.Difference(reserve)
    lost = core.Difference(clipped).GetArea()
    if not clipped.IsValid() or any(clipped.Intersection(g).GetArea() > 1e-6 for g in reserves.values()):
        raise ValueError("Work cut is invalid or overlaps an exclusion")
    if lost > 1e-6 and not blocked:
        raise ValueError("Clipping removed nominal carriageway outside the declared conflicts")
    notes = {'status': 'REJECT_CORE_CONFLICT' if blocked else 'RESERVE_SCREEN_ONLY',
            'arms': arms, 'reservations': data, 'core_conflicts': blocked,
            'core_union_m2': round(core.GetArea(), 5), 'work_union_m2': round(work.GetArea(), 5),
            'work_area_after_exclusions_m2': round(clipped.GetArea(), 5),
            'core_area_removed_by_exclusions_m2': round(lost, 5),
            'connected_work_polygon': clipped.GetGeometryName() == 'POLYGON',
            'limits': 'Plan-view source-width strips with flat caps; no swept paths, kerb return radii, crossfall, drainage, material or collider. No hold is released.'}


    features = []
    for id, geometry in [('J17-core', core), ('J17-clipped-works', clipped), *reserves.items()]:
        features.append({'type': 'Feature', 'properties': {'id': id},
                         'geometry': json.loads(geometry.ExportToJson())})
    return notes, {'type': 'FeatureCollection', 'name': 'J17 game-local X/Z metres, not geographic',
                   'features': features}


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--sketch', help='Write plan geometry as game-local X/Z GeoJSON')
    cli.add_argument('--verify', action='store_true', help='Fail if the bounded sketch does not fit')
    args = cli.parse_args()
    notes, sketch = screen()
    print(json.dumps(notes, indent=2))
    if args.sketch:
        from pathlib import Path
        Path(args.sketch).write_text(json.dumps(sketch, separators=(',', ':')) + '\n')
    if args.verify and (notes['core_conflicts'] or not notes['connected_work_polygon']):
        raise SystemExit(1)
