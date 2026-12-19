"""Exact J25+R401 spur polygon audit; R405 shared local envelope is the only branch treatment."""
import argparse
import json
from pathlib import Path

from e03_west_footprint import union
from next_road_spans import footprint_checks, polygon, rect
from road_followup_audit import reserve_geometry
from west_footway_footprints import reserves

def verify(p):
    geo=json.loads(p.read_text())
    common,wider,land=reserve_geometry()
    guard=common|wider['R401']|wider['R405']|wider['R403']|wider['R404']
    for item in ('R401','R405','J25'):guard.pop(item,None)
    guard.update({k:v for k,v in reserves().items() if k.startswith('BatchFormation:') and k!='BatchFormation:ReserveR401Spur'})
    for f in Path('docs/breakwater-docks/qa').glob('*exact.json'):
        for k,q in json.loads(f.read_text()).get('walk',{}).items():
            guard['ExactFootway:'+k]=union(q['cut']+q['caps'])
    formation=polygon(geo['formation_xz'])
    assert formation.IsValid() and land.Contains(formation)
    relevant={k:formation.Distance(q) for k,q in guard.items() if k in ('PC44:1','PC45:1','PC46:1','W402','K5-07','K5-08')}
    assert all(c>=.4 for c in relevant.values()),relevant
    forms={'formation':formation}
    foot=[]
    for cap in geo['terminals']:
        x0,x1,z=cap['left_x'],cap['right_x'],cap['z']
        forms['cap:'+cap['id']]=rect((x0,z-.09,x1,z+.09))
        foot.append(cap['id'])
    assert sorted(foot)==['Inbound122','PairedThroat','SpurNorth']
    out={}
    for phase,g in forms.items():
        n=footprint_checks(g,[(k,v,v.GetEnvelope()) for k,v in guard.items()],8.)
        assert not n or n[0][0]>=.4,(phase,n[:12])
        out[phase]={'area_m2':round(g.GetArea(),6),'nearest_m':{k:round(d,6) for d,k in n[:10]}}
    return {'status':'CLOSED_J25_SPUR_NATIVE_INPUT_EXACT_FOOTPRINT', 'road':'R401',
            'crossings_clearance_m':{k:round(d,6) for k,d in relevant.items()},'witness':out}
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('geometry',type=Path)
    print(json.dumps(verify(p.parse_args().geometry),indent=2))
