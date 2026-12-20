import sys,json,hashlib,math
from collections import defaultdict
from pathlib import Path
logs=Path(sys.argv[1]); q=Path(sys.argv[2]); mode='E03_ORDER '
prior=json.loads((q/'e03-native-tapered-blend.json').read_text())
release,=[l for l in (logs/'release.log').read_text().splitlines() if l.startswith('E03_STOCK_RELEASE_CONTROLS ')]
assert hashlib.sha256(release.encode()).hexdigest()=='6e5b9f0aef1ee7b9e5d2206d647c405e49c8b86e56c4b86f021a5bf99e4b985b'
output={'release_controls_sha256':hashlib.sha256(release.encode()).hexdigest()}
def span(vals): return [min(vals),max(vals)] if vals else []
for name in ('central','east'):
 ls=(logs/f'{name}.log').read_text().splitlines()
 for prefix,key in [('CLOSED_SURVEYED_NATIVE_RIDE ','stock_report_sha256'),('E03_BLEND_RAYS ','support_height_report_sha256')]:
  l,={l for l in ls if l.startswith(prefix)}
  assert hashlib.sha256(l.encode()).hexdigest()==prior['routes'][name]['crown'][key], (name,key)
 groups=defaultdict(list); seen={}
 for s in ls:
  if s.startswith(mode):
   r=json.loads(s.removeprefix(mode))
   key=(r['trial'],r['tick'])
   if key in seen:
    assert seen[key]==r, key
    continue
   seen[key]=r
   groups[r['trial']].append(r)
 for trial,rs in groups.items():
  bad=[r for r in rs if not r['floor']]
  near=[r for r in rs if r['floor'] and r['slide']['floor_before'] and any(abs(r['tick']-b['tick'])<=3 for b in bad)]
  def row(r):
   o=r['slide']; v=o['request']; fs=[o['face_'+a] for a in ('start','mid','end')]
   assert all(f and f['owner']==fs[0]['owner'] for f in fs)
   expected='E03CentralCarriageway' if name=='central' else 'E03J17ApproachCarriageway'
   assert expected in fs[0]['owner'], fs[0]['owner']
   down=lambda k: round(-1e6*o[k]['travel'][1],3) if o[k]['hit'] else None
   gaps=[down(k) for k in ('down_start','down_end','down_after')]
   return {'tick':r['tick'],'faces':[f['face'] for f in fs],
    'signed_motion_normal_um':[round(sum(a*b for a,b in zip(f['n'],v))*1e6,3) for f in fs],
    'clearance_center_change_um':round((v[1]-(fs[-1]['p'][1]-fs[0]['p'][1]))*1e6,3),
    'capsule_down_um':gaps,'capsule_endpoint_change_um':round(gaps[1]-gaps[0],3) if all(g is not None for g in gaps[:2]) else None,
    'endpoint_recovery':o['end_recovery']['hit'],'start_recovery':o['start_recovery']['hit']}
  ans={k:[row(r) for r in v] for k,v in [('loss',bad),('healthy_up',[r for r in near if r['slide']['input_dot_up']>0]),('healthy_nonup',[r for r in near if r['slide']['input_dot_up']<=0])]}
  for k,rs in ans.items():
   print(name,trial,k,len(rs),[span([r['signed_motion_normal_um'][i] for r in rs]) for i in range(3)],'center',span([r['clearance_center_change_um'] for r in rs]),'capsule',span([r['capsule_endpoint_change_um'] for r in rs if r['capsule_endpoint_change_um'] is not None]),'face change',sum(len(set(r['faces']))>1 for r in rs),'endpoint recovery',sum(r['endpoint_recovery'] for r in rs))
  output[name+': '+trial]=ans
Path(sys.argv[3]).write_text(json.dumps(output,indent=1)+'\n')
