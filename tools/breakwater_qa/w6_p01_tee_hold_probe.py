"""Guard-screen the W6-P01 hard approach, without editing survey or Godot geometry."""
import json

from w6_b01_walk_screen import (
    footprint_checks, get, hold_shapes, physical, polygon, reserve_geometry,
)

MINIMUM = 0.4
KERB_X = -325.84
AXIS_Z = -60.0
HARD_WIDTH = 2.32


def deck(x):
    lo, hi = AXIS_Z - HARD_WIDTH / 2, AXIS_Z + HARD_WIDTH / 2
    return polygon([(KERB_X, lo), (x, lo), (x, hi), (KERB_X, hi)])


def probe():
    plan = get('Breakwater_Docks_Masterplan_R7_1.json')
    traffic = get('R7_2_Traffic_and_Detail_Register.json')
    rows = {row['id']: row for row in plan['items']}
    assert rows['W6-B01']['width'] == rows['W6-P01']['width'] == 2
    assert rows['W6-P01']['points'] == [[-319, -60], [-323, -60], [-327, -60]]
    reserves, _, land = reserve_geometry()
    holds = {key: value[2] for key, value in hold_shapes(traffic).items()}
    registered = {
        row['id']: g for row in plan['items']
        if row['layer'] in ('paths', 'roads', 'skate_routes', 'parking_access')
        and (g := physical(row)) is not None
    }
    groups = {'reserve': reserves, 'traffic_hold': holds, 'survey_physical': registered}
    guards = [
        (ns + ':' + key, g, g.GetEnvelope())
        for ns, group in groups.items() for key, g in group.items()
        if key not in ('W6-B01', 'W6-P01')
    ]

    def screen(x):
        face = deck(x)
        assert face.IsValid() and land.Contains(face)
        return {'x_m': x, 'length_m': x - KERB_X,
                'near_m': {key: d for d, key in footprint_checks(face, guards, 2.)}}

    def envelope(x):
        return deck(x).Distance(reserves['ENV-FT02'])

    # As these rectangles expand east, their distance to any fixed guard cannot increase.
    lo, hi = -325.8, -325.0
    assert envelope(lo) >= MINIMUM > envelope(hi)
    for _ in range(60):
        mid = (lo + hi) / 2
        if envelope(mid) >= MINIMUM:
            lo = mid
        else:
            hi = mid
    samples = [screen(x) for x in (lo, -325., -324., -323., -322., -321., -319.)]
    assert samples[1]['near_m']['reserve:ENV-FT02'] < MINIMUM
    assert samples[-1]['near_m']['reserve:R74-link:FT02'] == samples[-1]['near_m']['reserve:P01'] == 0.
    return {'status': 'HELD_PLAN_ONLY', 'axis_z_m': AXIS_Z, 'clear_width_m': 2.,
            'hard_width_m': HARD_WIDTH, 'minimum_guard_m': MINIMUM,
            'guard_source_group_sizes': {ns: len(group) for ns, group in groups.items()},
            'guard_records_checked': len(guards), 'b01_east_kerb_x_m': KERB_X,
            'env_ft02_x_bracket_m': [lo, hi], 'env_ft02_length_bracket_m': [lo - KERB_X, hi - KERB_X],
            'env_ft02_distances_m': [envelope(lo), envelope(hi)], 'samples': samples,
            'approved_connection': False, 'native_owner_or_barrier_change': False}


if __name__ == '__main__':
    print(json.dumps(probe(), indent=2))
