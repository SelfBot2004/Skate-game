import json, pathlib, hashlib, sys
d=pathlib.Path(sys.argv[1]); cohorts={}
for name, prefix, expected in [('release','E03_STOCK_RELEASE_CONTROLS ','6e5b9f0aef1ee7b9e5d2206d647c405e49c8b86e56c4b86f021a5bf99e4b985b'),('ridge','E03_SYNTHETIC_SUPPORT_AB ','11b5549c2eb070bfe244b15f3fd8536babbd66b1582d7177867b07638bcadda8')]:
 lines=(d/(name+'.log')).read_text().splitlines()
 [result]=[x for x in lines if x.startswith(prefix)]
 assert hashlib.sha256(result.encode()).hexdigest()==expected
 rows=[json.loads(x[9:]) for x in lines if x.startswith('E03_CONT ')]
 if name=='release':
  cases=[r for r in rows if abs(r['vx'])>5 and not r['after'] and abs(r['x']-18)<0.5]
  assert len(cases)==2
  cohorts['crest']=cases
 else:
  cases=[r for r in rows if not r['after']]
  assert len(cases)==48
  cohorts['miss']=cases
  nearby={r['tick'] for r in cases}
  cohorts['uphill_grounded']=[r for r in rows if r['after'] and r['up']>0 and any(r['tick']+i in nearby for i in [-3,-2,-1,1,2,3])]
data={}
for k, rows in cohorts.items():
 assert not any(v is None for r in rows for s in r['rows'] for v in s)
 data[k]={'n':len(rows),'lowest_residual_mm_at_horizon':[[min(r['rows'][i][j] for r in rows for i in range(3)),max(min(r['rows'][i][j] for i in range(3)) for r in rows)] for j in range(1,4)]}
data['crest']['samples']=cohorts['crest']
print(json.dumps(data,indent=2))
