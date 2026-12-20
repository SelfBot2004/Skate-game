"""GDAL/OGR gate for the actual emitted opt-in north yard asset envelopes."""
import argparse
import hashlib
import json
from pathlib import Path

from next_road_spans import ADVISORY, get, line, polygon, rect, registered_buffers, site
from western_freight_asset_clearance import planned_footprint
from w402_lower_extension_screen import context

STOCK = {
 "Y01": [(-296.5,109),(-295.5,104),(-295.5,100)],
 "Y02": [(-215.5,114),(-215.5,88),(-214.5,109)],
}

def audit(cfg,native):
    assert native['pass'] and not native['collision_objects']
    actual={r['id']:r for r in native['groups']}
    assert len(actual)==len(cfg['placements'])==12
    for k,s in cfg['types'].items():
        src=json.loads(Path(s['source_manifest']).read_text())
        assert src['license']==s['license']=='CC0-1.0'
        digest=hashlib.sha256(Path(s['asset'][6:]).read_bytes()).hexdigest()
        assert digest==s['sha256'] and digest in json.dumps(src), k
    _,_,spans,spatial,land=context()
    plan=get("Breakwater_Docks_Masterplan_R7_1.json")
    for row in plan['items']:
        if row['layer'] not in ADVISORY:
            geom=site(row)
            if geom is not None and not geom.IsEmpty():
                spatial.setdefault(row['id'],geom if geom.IsValid() else geom.MakeValid())
    for group in registered_buffers(get("R7_2_Traffic_and_Detail_Register.json")).values():
        spatial.update(group)
    for r in get("R7_4_Integration_and_Stunt_Register.json")["ground_stunt_assembly_register"]:
        spatial[r["id"]+"-stunt"]=polygon(r["envelope_polygon_xz"])
        if len(r["access_link_xz"])>1:
            spatial[r["id"]+"-access"]=line(r["access_link_xz"]).Buffer(.30,16)
    prior,kept={},{}
    for folder in ('western_freight_assets','custom_freight'):
        old=json.loads(Path(f'examples/breakwater_r74/{folder}/PLACEMENT.json').read_text())
        for row in old['placements']:
            prior[row['id']]=planned_footprint(row,old['types'][row['type']])
        for y,lanes in old['kept_unoccupied'].items():
            kept.setdefault(y,[]).extend(map(rect,lanes))
    other={host:[rect((x-.61,z-.41,x+.61,z+.41)) for x,z in rows] for host,rows in STOCK.items()}
    report={}
    for row in cfg['placements']:
        id,host=row['id'],row['host']
        a=actual[id]
        g=rect(a['bounds'])
        reserve=min((g.Distance(shape),key) for key,shape in spatial.items() if key!=host)
        previous=min((g.Distance(shape),key) for key,shape in prior.items())
        lane=min(g.Distance(shape) for shape in kept[host])
        stock=min(g.Distance(shape) for shape in other[host])
        assert spatial[host].Buffer(-.35).Contains(g) and land.Contains(g),id
        assert reserve[0]>=.40 and previous[0]>=.30 and lane>=.25 and stock>=.40,(id,reserve,previous,lane,stock)
        report[id]=dict(host=host, reserve_m=reserve[0], reserve=reserve[1], previous_prop_m=previous[0],previous_prop=previous[1], moving_lane_m=lane, parallel_group_m=stock)
        prior[id]=g
    return dict(scope='OPT_IN_VISUAL_ASSETS_ONLY_NO_ROUTE_OR_NATIVE_FULL_MAP',registered_guards=len(spatial)-1,model_instances=native['models'],placements=report)

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('cfg',type=Path);p.add_argument('native',type=Path);a=p.parse_args()
    print(json.dumps(audit(json.loads(a.cfg.read_text()),json.loads(a.native.read_text())),indent=2))
