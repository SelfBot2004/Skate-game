"""J17 dimensioned plan screen with centreline turn witnesses; keeps all holds."""
import argparse
import json
import math
from pathlib import Path
from osgeo import ogr
from j17_single_owner_screen import authored_north_portal, screen
from j17_preflight import at, get, polygon

KERB = .15
CLEAR = .10
STEP = .02
LEAD = 9.
# Rear axle reference: front overhang + wheelbase, rear overhang,
# body half-width, illustrative minimum rear-axle bend radius.
VEHICLES = {"service_van": (3.8, 1.15, 1.05, 5.),
            "rigid_freight": (6., 2.2, 1.275, 8.)}


def add(a, b, s=1.):
    return a[0] + s*b[0], a[1] + s*b[1]


def left(a):
    return -a[1], a[0]


def dot(a, b):
    return sum(x*y for x, y in zip(a, b))


def unit(a):
    return tuple(x/math.hypot(*a) for x in a)


def pose_line(a, b, heading):
    n = max(1, math.ceil(math.dist(a, b)/STEP))
    return [(add(a, add(b, a, -1), i/n), heading) for i in range(n+1)]


def poses(a, b, radius):
    p, u, _ = a
    q, v, _ = b
    cross = dot(left(u), v)
    if abs(cross) < 1e-6:
        raise ValueError("Parallel arms")
    ix = add(p, u, dot(left(v), add(q, p, -1))/(-cross))
    # Travel into junction along u and out along -v.
    angle = math.acos(max(-1., min(1., -dot(u, v))))
    tangent = radius*math.tan(angle/2)
    start, end = add(ix, u, -tangent), add(ix, v, -tangent)
    # Inside the hold, or report this alternative as no valid fit rather
    # than silently carrying the turn around a cap outside our envelope.
    if dot(add(start, p, -1), u) < 0 or dot(add(end, q, -1), v) < 0:
        return []
    sign = -math.copysign(1., cross)
    centre = add(start, left(u), sign*radius)
    assert math.isclose(math.dist(centre, end), radius, abs_tol=1e-8)
    n = max(1, math.ceil(angle*radius/STEP))
    heading = math.atan2(u[1], u[0])
    arc = []
    for i in range(n+1):
        h = heading + sign*angle*i/n
        d = math.cos(h), math.sin(h)
        arc.append((add(centre, left(d), -sign*radius), d))
    return (pose_line(add(p, u, -LEAD), start, u)[:-1] + arc
            + pose_line(end, add(q, v, -LEAD), add((0., 0.), v, -1))[1:])


def plan_inputs(align_north=False):
    source, geo = screen(align_north)
    g = {f['properties']['id']: ogr.CreateGeometryFromJson(json.dumps(f['geometry']))
         for f in geo['features']}
    core, works = (g.pop('J17-core'), g.pop('J17-clipped-works'))
    terrain = get('Breakwater_Docks_R7_1_Terrain_and_Levels.json')
    profiles = terrain['road_profiles']
    arms = {}
    keep = None
    portals = {}
    for label, road, direction in [('south', 'E02', 1), ('north', 'E02', -1), ('west', 'E03', 1)]:
        data = source['arms'][road]
        s = data['hold_m'][0 if direction == 1 else 1]
        st = next(x['stations_m_x_z_y'] for x in profiles if x['id'] == road)
        p = at(st, s)[:2]
        d = unit(add(at(st, s+direction*.25)[:2], p, -1.))
        y = at(st, s)[2]
        if align_north and label == 'north':
            aligned = authored_north_portal(terrain, get('R7_4_Integration_and_Stunt_Register.json'), s)
            p, d, y = aligned['xz'], aligned['inward_xz'], aligned['datum_y_m']
        arms[label] = (p, d, data['width_m']/2)
        portals[label] = {'xz': p, 'inward_xz': d, 'half_width_m': arms[label][2],
                          'road': road, 'chainage_m': s, 'datum_y_m': y}
        clip = polygon([add(add(p, d, x), left(d), z) for x,z in
                        [(0,-100), (100,-100), (100,100), (0,100)]])
        keep = clip if keep is None else keep.Intersection(clip)
    return core, works, g, arms, keep, portals


def fillet_pavement(core, keep, radius):
    return core.Buffer(radius, 48).Buffer(-radius, 48).Union(core).Intersection(keep)


def screen_kerbs_and_turns(align_north=False):
    core, works, g, arms, keep, _ = plan_inputs(align_north)
    # Only near the junction. Explicitly exclude the three terminal faces
    # via the same half-planes; these are not across-road kerbs or reopened exits.
    variants = []
    layouts = {}
    for radius in (2., 4., 6.):
        pavement = fillet_pavement(core, keep, radius)
        kerb = pavement.Buffer(KERB, 48).Intersection(keep).Difference(pavement)
        paved_loss = core.Difference(pavement).GetArea()
        work_over = pavement.Union(kerb).Difference(works).GetArea()
        margins = {k: round(kerb.Distance(v), 5) for k,v in g.items()}
        ok = (pavement.IsValid() and kerb.IsValid() and paved_loss < 1e-6
              and work_over < 1e-6 and min(margins.values()) >= CLEAR)
        variants.append({'radius_m':radius, 'passes_plan':ok,
                         'fillet_asphalt_m2':round(pavement.Difference(core).GetArea(),5),
                         'nominal_core_loss_m2':round(paved_loss,7),
                         'outside_works_m2':round(work_over,7),
                         'kerb_to_reserves_m':margins})
        if ok:
            layouts[radius] = pavement
    sweeps = []
    for kr, pavement in layouts.items():
        for a,b in [('south','west'), ('west','south'), ('north','west'), ('west','north')]:
            for vehicle,(front,rear,half,minimum) in VEHICLES.items():
                why = None
                worst_out = 0.
                worst_reserve = float('inf')
                sample = poses(arms[a], arms[b], minimum)
                if not sample:
                    why = 'TURN_WOULD_START_OUTSIDE_HOLD'
                extended = pavement.Clone()
                for p,d,width in (arms[a],arms[b]):
                    # Straight virtual leads only to handle a vehicle straddling
                    # a sampled boundary. Not modelled approaches or a route.
                    ext = polygon([add(add(p,d,x),left(d),z) for x,z in
                                  [(-20,-width),(.0001,-width),(.0001,width),(-20,width)]])
                    extended = extended.Union(ext)
                # Each physical point moves at most ds*(1 + corner_radius/R)
                # between samples. Pad the rectangles by this bound to cover
                # unsampled motion, plus a distinct 0.10 m plan allowance.
                pad = CLEAR + STEP*(1 + math.hypot(max(front,rear),half)/minimum)
                for p,d in sample:
                    footprint = polygon([add(add(p,d,x),left(d),z) for x,z in
                                         [(-rear,-half),(front,-half),(front,half),(-rear,half)]])
                    swept = footprint.Buffer(pad, 16)
                    worst_out = max(worst_out, swept.Difference(extended).GetArea())
                    # Report fixed reserves within the hold only; virtual leads
                    # have not been surveyed or verified.
                    in_hold = swept.Intersection(keep)
                    if not in_hold.IsEmpty():
                        worst_reserve = min(worst_reserve, *(in_hold.Distance(x) for x in g.values()))
                if sample and (worst_out > 1e-7 or worst_reserve <= 0):
                    why = 'ENVELOPE_LEAVES_PAVEMENT_OR_TOUCHES_RESERVE'
                sweeps.append({'kerb_return_radius_m':kr, 'from':a, 'to':b, 'proxy':vehicle,
                               'rear_axle_turn_radius_m':minimum, 'samples':len(sample),
                               'max_outside_pavement_m2_per_sample':round(worst_out,6) if sample else None,
                               'min_in_hold_reserve_clearance_m':round(worst_reserve,5) if math.isfinite(worst_reserve) else None,
                               'status':why or 'PLAN_WITNESS_ONLY'})
    return {'status':'PLAN_ONLY_ALL_HOLDS_RETAINED', 'kerb_width_m':KERB,
            'plan_clearance_allowance_m':CLEAR, 'max_axle_step_m':STEP,
            'vehicle_proxy_front_rear_halfwidth_minradius_m':VEHICLES,
            'kerb_variants':variants, 'sweeps':sweeps,
            'scope':'Centred forward-only circular-path witnesses; no lane assignment, optimality, grade, drainage, collider or freight clearance approval. Straight virtual leads are not verified. No hold changes.'}


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--verify', type=Path, help='Compare live result against recorded evidence')
    args = cli.parse_args()
    result = screen_kerbs_and_turns()
    encoded = json.dumps(result, indent=2) + '\n'
    if args.verify and args.verify.read_text() != encoded:
        raise SystemExit('J17 turn screen differs from checked-in evidence')
    print(encoded, end='')
