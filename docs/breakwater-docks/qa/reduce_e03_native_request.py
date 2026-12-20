# Use Central/East/release logs as <route>-0.log and <route>-1.log.
# Arguments: log directory, prior e03-native-tapered-blend.json, output JSON.
import hashlib
import json
import sys
from pathlib import Path
from math import dist

REPORT = 'CLOSED_SURVEYED_NATIVE_RIDE '
TRACE = 'E03_ORDER '
RAYS = 'E03_BLEND_RAYS '
RELEASE = 'E03_STOCK_RELEASE_CONTROLS '
logs, previous, output = map(Path, sys.argv[1:4])

def lines(route, trace, mark):
    path = logs / f'{route}-{trace}.log'
    all_lines = path.read_text().splitlines()
    assert not any('SCRIPT ERROR' in l or 'Parse Error' in l for l in all_lines), path
    return [l for l in all_lines if l.startswith(mark)]

def singleton(route, trace, mark):
    raw, = lines(route, trace, mark)
    return raw, json.loads(raw.removeprefix(mark))

def sha(raw):
    return hashlib.sha256(raw.encode()).hexdigest()

def result_gap_mm(result):
    return round(dist([0, 0, 0], result['travel']) * 1000, 6) if result['hit'] else None

def reduced_witness(r):
    o = r['slide']
    actual = [b-a for a, b in zip(o['pre'],o['post'])]
    return {
        'tick': r['tick'], 'station': round(r['station'], 7), 'lateral_m': round(r['side'], 7),
        'floor_before': o['floor_before'], 'floor_after': o['floor_after'],
        'input_v': o['input'], 'previous_v': o['before_forces'],
        'input_dot_prior_normal_mps': o['input_dot_previous_normal'],
        'prior_floor_normal': o['prior_normal'], 'result_v': o['post_velocity'],
        'actual_vs_requested_mm': round(1000 * dist(actual,o['request']), 6),
        'actual_vs_swept_travel_mm': round(1000 * dist(actual,o['forward']['travel']), 6),
        'initial_recovery_travel_mm': result_gap_mm(o['start_recovery']),
        'initial_recovery_contacts': o['start_recovery'].get('contacts', []),
        'slides': [v[:2] for v in o['slides']],
        'forward_contacts': o['forward'].get('contacts',[]),
        'forward_recovery_contacts': o['forward_with_recovery'].get('contacts',[]),
        'down_gap_mm': result_gap_mm(o['down_after']),
        'down_floor': [v[0] for v in o['down_after'].get('contacts',[])],
    }

def range_pair(data):
    return [min(data), max(data)] if data else []

def aggregate(rows):
    rs = [r['slide'] for r in rows]
    return {
        'count': len(rows), 'forward_hit': sum(r['forward']['hit'] for r in rs),
        'forward_hit_with_recovery': sum(r['forward_with_recovery']['hit'] for r in rs),
        'start_recovery_hit': sum(r['start_recovery']['hit'] for r in rs),
        'positive_world_y': sum(r['input_dot_up'] > 0 for r in rs),
        'actual_slide_contact': sum(bool(r['slides']) for r in rs),
        'down_probe_hit': sum(r['down_after']['hit'] for r in rs),
        'start_recovery_nonzero_travel': sum((result_gap_mm(r['start_recovery']) or 0) > 0 for r in rs),
        'raw_requested_world_y_mps': range_pair([r['input_dot_up'] for r in rs]),
        'raw_requested_prior_normal_mps': range_pair([r['input_dot_previous_normal'] for r in rs]),
        'down_sweep_gap_mm': range_pair([v for r in rs if (v := result_gap_mm(r['down_after'])) is not None]),
    }

old = json.loads(previous.read_text())
evidence = {'engine_build': old['engine_build'], 'fixed_hz': 60, 'fixtures': {}}
for route in ('central', 'east'):
    raw, report = singleton(route, 1, REPORT)
    assert raw == singleton(route, 0, REPORT)[0]
    assert sha(raw) == old['routes'][route]['crown']['stock_report_sha256'], (route, sha(raw))
    ray_raw, ray_report = singleton(route, 1, RAYS)
    assert ray_raw == singleton(route, 0, RAYS)[0]
    assert sha(ray_raw) == old['routes'][route]['crown']['support_height_report_sha256']
    assert ray_report['invalid'] == 0 and len(ray_report['heights']) == 440
    assert report['stock_controller'] and not report['qa_contact_assist']
    assert len(report['physical_terminal_rays']) == 10 and all(x['pass'] for x in report['physical_terminal_rays'])
    assert not lines(route, 0, TRACE)
    rows = [json.loads(line.removeprefix(TRACE)) for line in lines(route, 1, TRACE)]
    assert rows
    fixture = {'unchanged_report_sha256': sha(raw), 'unchanged_ray_report_sha256': sha(ray_raw), 'cases': []}
    evidence['fixtures'][route] = fixture
    for t in report['trials']:
        rs = [r for r in rows if r['trial'] == t['name']]
        assert all(r['floor'] == r['slide']['floor_after'] for r in rs)
        assert all(r['observer_frame'] == r['slide']['frame'] for r in rs)
        assert all(r['slide']['floor_before'] and not r['slide']['popped'] for r in rs if not r['floor'])
        assert all(abs(r['slide']['delta'] - 1/60) < 1e-8 for r in rs)
        assert all(r['slide']['platform_velocity'] == [0,0,0] for r in rs)
        missed = [r for r in rs if not r['floor']]
        witness = {w['tick']: w for w in t['loss_trace']}
        assert all(w['capsule_sweep']['floor'] == w['support'] for w in witness.values())
        assert not t['off_body'] and [r['tick'] for r in missed] == [r['tick'] for r in t['loss_trace']]
        healthy = [r for r in rs if r['floor'] and r['slide']['grounded'] and any(0 < abs(r['tick'] - m['tick']) <= 3 for m in missed)]
        before_guard = [r for r in missed if t['guard_tick'] < 0 or r['tick'] < t['guard_tick']]
        at_guard = [r for r in missed if t['guard_tick'] == r['tick']]
        after_guard = [r for r in missed if 0 <= t['guard_tick'] < r['tick']]
        assert t['guard_tick']==58 and t['stopped'] if t['kind']=='held' else not t['guard_contact'] and t['goal_reached']
        fixture['cases'].append({
            'name':t['name'],'guard_tick':t['guard_tick'],'flags':t['floor_losses'],
            'no_guard_or_before_guard': aggregate(before_guard),'first_guard': aggregate(at_guard),'after_guard': aggregate(after_guard),
            'healthy_neighbours': aggregate(healthy),
            'loss_witnesses': [reduced_witness(r) | {'native_harness_support': witness[r['tick']]['capsule_sweep']} for r in missed],
            'healthy_examples': [reduced_witness(r) for r in healthy[:3]],
        })
raw, rel = singleton('release', 1, RELEASE)
assert raw == singleton('release', 0, RELEASE)[0]
assert not rel['issues'] and len(rel['results']) == 12
assert rel['results'] == json.loads(previous.with_name('e03-crown-blend-native.json').read_text())['release_results']
assert all(t['landed'] and t['longest_air_ticks'] == (59 if t['jump_input'] else 48) for t in rel['results'])
evidence['release_controls'] = {'trials': len(rel['results']), 'unchanged_on_off_sha256': sha(raw), 'issues': rel['issues']}
# Keep the top-level readable and one fixture per line for compact transfer.
header = {k: v for k, v in evidence.items() if k != 'fixtures'}
packed = lambda d: json.dumps(d, separators=(',', ':'), allow_nan=False)
output.write_text(packed(header)[:-1] + ',\n"fixtures":{\n' +
                  ',\n'.join(f'{packed(k)}:{packed(v)}' for k, v in evidence['fixtures'].items()) + '\n}}\n')
for route, fixture in evidence['fixtures'].items():
    for c in fixture['cases']:
        print(route, c['name'], {k:v for k,v in c.items() if not k.endswith(('witnesses','examples'))})
