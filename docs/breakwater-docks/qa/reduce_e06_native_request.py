import sys,json,hashlib
from pathlib import Path
from collections import defaultdict
root, baseline, dest = map(Path,sys.argv[1:4])
def record(p):
    logs=p.read_text().splitlines()
    assert not any(l.startswith(('SCRIPT ERROR:','ERROR:')) for l in logs), p
    line,=[l for l in logs if l.startswith('CLOSED_SURVEYED_NATIVE_RIDE ')]
    return logs,line,json.loads(line.split(' ',1)[1])
_,a,d=record(root/'off.log')
logs,b,_=record(root/'on.log')
assert a==b
s=json.loads(baseline.read_text())
assert s['scene']==d['scene'] and s['trial_count']==d['trial_count']==48
assert d['stock_controller'] and not d['qa_contact_assist']
assert sum(x['pass'] for x in d['trials'])==s['strict_pass']==24
assert sum(x['floor_losses'] for x in d['trials'])==s['floor_losses']==230
assert d['physical_terminal_rays']==s['physical_terminal_rays'] or (len(d['physical_terminal_rays'])==10 and all(x['pass'] for x in d['physical_terminal_rays']))
for tr,x in zip(d['trials'],s['trials'],strict=True):
    assert all(x[k]==tr[k] for k in ('name','kind','pass','floor_losses','stopped','guard_contact','wheel_ray_misses','errors')), (tr['name'],x['name'])
def span(v):
    return [min(v),max(v)] if v else []
def summary(rs):
    m=[x['motion'] for x in rs]
    return dict(count=len(m),paving=sum(x['support']=='E06WorkshopCarriageway' for x in rs),
        grounding_pre=sum(x['floor_before'] for x in m),starting_recovery=sum(x['start_recovery']['hit'] for x in m),
        forward_hits=sum(x['forward']['hit'] for x in m),recovery_report_hits=sum(x['forward_with_recovery']['hit'] for x in m),
        after_down_hits=sum(x['down_after']['hit'] for x in m),
        world_y_positive=sum(x['input_dot_up']>0 for x in m),
        velocity_along_previous_normal=span([x['input_dot_previous_normal'] for x in m]),
        world_y_velocity=span([x['input_dot_up'] for x in m]),
        actual_plane_mm=span([sum((b-a)*n for a,b,n in zip(x['pre'],x['post'],x['prior_normal']))*1000 for x in m]),
        motion_slide=sum(bool(x['slides']) for x in m),
        actual_wall=sum(x['wall_after'] for x in m),
        collided_bodies=sorted({label[0] for x in m for label in x['slides']}))
by=defaultdict(list)
for l in logs:
    if l.startswith('E06_ORDER '):
        x=json.loads(l.split(' ',1)[1]); by[x['name']].append(x)
out={}; cohorts=defaultdict(list)
for t in d['trials']:
    name=t['name']
    if name not in by: continue
    rs=by[name]
    bad=[x for x in rs if not x['floor']]
    assert [x['tick'] for x in bad]==[x['tick'] for x in t['loss_trace']],name
    near=[x for x in rs if x['floor'] and x['motion']['floor_before'] and any(abs(x['tick']-z['tick'])<=3 for z in bad)]
    assert all(x['floor']==x['motion']['floor_after'] for x in rs)
    group=t['kind']
    cohorts[group+'_loss'].extend(bad)
    cohorts[group+'_healthy_up'].extend(x for x in near if x['motion']['input_dot_up']>0)
    cohorts[group+'_healthy_nonup'].extend(x for x in near if x['motion']['input_dot_up']<=0)
    out[name]={'frames':len(rs),'first_guard_tick':t['guard_tick'],'losses_at_guard':sum(x['tick']==t['guard_tick'] for x in bad),'loss_ticks':[x['tick'] for x in bad],'loss':summary(bad),'healthy':summary(near)}
assert len(by)==16
data={'native_result_sha256':hashlib.sha256(a.encode()).hexdigest(),'strict_pass':24,'trials_total':48,'floors_lost':230,
      'terminal_rays_passed':10,'cohorts':{k:summary(v) for k,v in cohorts.items()},'selected_trials':out}
dest.write_text(json.dumps(data,indent=2)+'\n')
print(json.dumps(data['cohorts'],indent=2))
