#!/usr/bin/env python3
"""Emit the held E04 positive footway proposal; never install it."""
import argparse
import json
import math
from pathlib import Path
from struct import pack, unpack

from east_link_reservations import guards
from j16_p71d_grade_screen import ease, footprint, g, macro, road_y, xy
from next_road_spans import get

S0, S1 = 8.5, 15.5
U0, U1 = 3.16, 4.96
BLEND_END, OLD_FADE = 11.75, 14.25
CONFIG = Path('examples/breakwater_r74/e04_p71_approach/east_through_e04.json')


def established(s, u):
    return road_y(s, 3.) + .12 + (u-U0)*.015


def proposed(s, u):
    t = ease((s-S0)/(BLEND_END-S0))
    return (1-t)*macro(s, u) + t*established(s, u)


def start_breakpoints():
    x0, z0 = xy(S0, U0)
    x1, z1 = xy(S0, U1)
    marks = {U0, U1}
    for a, b, origin in ((x0, x1, g['x_origin']), (z0, z1, g['z_origin']),
                         (x0+z0, x1+z1, g['x_origin']+g['z_origin'])):
        lo, hi = sorted((a, b))
        if lo == hi:
            continue
        for i in range(math.floor((lo-origin)/g['step'])+1, math.ceil((hi-origin)/g['step'])):
            t = (origin+i*g['step']-a)/(b-a)
            if 0 < t < 1:
                marks.add(U0+(U1-U0)*t)
    return sorted(marks)


def xyz(s, u, y):
    x, z = xy(s, u)
    return [x, y, z]


def peak_packed(faces):
    maximum = 0.
    for face in faces:
        a, b, c = [unpack('<fff', pack('<fff', *v)) for v in face]
        x, y, z = [j-i for i, j in zip(a, b)]
        wx, wy, wz = [j-i for i, j in zip(a, c)]
        ny = z*wx-x*wz
        assert ny < 0., 'Degenerate or reversed authored face'
        maximum = max(maximum, math.hypot(y*wz-z*wy, x*wy-y*wx)/abs(ny))
    return maximum


def emit():
    row = next(r for r in json.loads(CONFIG.read_text())['spans'] if r['id']=='E04P71Approach')
    assert (row['road'], row['section'], row['start_m']) == ('E04', 'left', S1)
    ss = [S0+(S1-S0)*i/140 for i in range(141)]
    us = sorted(set([U0+(U1-U0)*i/36 for i in range(37)] + start_breakpoints()))
    grid = [[(s, u, proposed(s, u)) for u in us] for s in ss]
    peak = (0., 0., 0.)
    facets = []
    for i in range(len(ss)-1):
        for j in range(len(us)-1):
            a, b, c, d = grid[i][j], grid[i+1][j], grid[i][j+1], grid[i+1][j+1]
            for base, along, across in ((a, b, c), (d, c, b)):
                ds = (along[2]-base[2])/(along[0]-base[0])
                du = (across[2]-base[2])/(across[1]-base[1])
                peak = max(peak, (math.hypot(ds, du), base[0], base[1]))
                facets.append([xyz(*base), xyz(*along), xyz(*across)])
    packed = peak_packed(facets)
    assert max(peak[0], packed)<.053
    patch = footprint(S0, S1, U0, U1)
    protected = guards('E04', get('R7_2_Traffic_and_Detail_Register.json'))
    nearest = sorted((patch.Distance(p), k) for k, p in protected.items())
    assert nearest[0][0]>=.40
    baseline_fade = footprint(OLD_FADE, S1, U0, U1)
    report = dict(scope='SURVEY_XYZ_EMITTER_ONLY_REQUIRES_OLD_FADE_REPLACEMENT_AND_NATIVE_OWNER_CAPTURE',
        station_m=[S0,S1], positive_clear_width_m=U1-U0, blend_end_station_m=BLEND_END,
        emitted_triangles=len(facets), peak_resultant_ratio_s_u=peak, peak_packed_ratio=packed,
        guards=len(protected), nearest_protected_m=nearest[:5], footprint_m2=patch.GetArea(),
        old_fade_requiring_explicit_partition_m2=patch.Intersection(baseline_fade).GetArea(),
        raw_start_step_if_no_blend_m=[established(S0,u)-macro(S0,u) for u in (U0,U1)],
        start_macro_breakpoint_xyz=[xyz(S0,u,macro(S0,u)) for u in start_breakpoints()],
        end_survey_y_pins=[established(S1,u) for u in (U0,U1)],
        start_sample_residual_m=max(abs(proposed(S0,u)-macro(S0,u)) for u in us),
        end_sample_residual_m=max(abs(proposed(S1,u)-established(S1,u)) for u in us))
    return report, facets


if __name__=='__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--xyz', action='store_true', help='include uncooked candidate triangles')
    a = cli.parse_args()
    report, facets = emit()
    if a.xyz:
        report['triangles_xyz'] = facets
    print(json.dumps(report,indent=None if a.xyz else 2))
