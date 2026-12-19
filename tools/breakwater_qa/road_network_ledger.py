#!/usr/bin/env python3
"""Build a road-network work ledger from the source survey + signed-off staging inputs.
No planning record or preview segment is counted as a released connection.
"""
import argparse
import hashlib
import json
from collections import defaultdict
from pathlib import Path


def read(p):
    return json.loads(Path(p).read_text())


def index(rows, key):
    out = {r[key]: r for r in rows}
    if len(rows) != len(out):
        raise ValueError(f'duplicate {key}')
    return out


def subtract(total, spans):
    now = 0.
    for lo, hi in spans:
        if lo > now:
            yield [round(now, 3), round(lo, 3)]
        now = hi
    if now < total:
        yield [round(now, 3), round(total, 3)]


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('register_dir', type=Path)
    ap.add_argument('staged_evidence', type=Path)
    ap.add_argument('output_json', type=Path)
    ns = ap.parse_args()
    src = ns.register_dir
    names = ['Breakwater_Docks_Masterplan_R7_1.json', 'Breakwater_Docks_R7_1_Terrain_and_Levels.json',
             'R7_2_Traffic_and_Detail_Register.json', 'R7_3_Whole_Map_Corrections.json',
             'R7_4_Integration_and_Stunt_Register.json']
    plan, terrain, traffic, revise, integration = [read(src / f) for f in names]
    lines = index([r for r in plan['items'] if r.get('layer') == 'roads'], 'id')
    roads = index(traffic['roads'], 'road')
    profiles = index(terrain['road_profiles'], 'id')
    staged = read(ns.staged_evidence)
    checks = defaultdict(list)
    for j in traffic['junctions']:
        for r in j['roads']:
            if r not in roads:
                raise ValueError(f'unknown road {r} in {j["id"]}')
            checks[r].append(j['id'])
    crossing = defaultdict(list)
    for c in traffic['physical_crossing_candidates']:
        if c['road'] not in roads:
            raise ValueError(f'unknown crossing road {c["road"]}')
        crossing[c['road']].append(c['id'])
    if set(roads)-set(lines) or set(roads)-set(profiles) or set(staged)-set(roads):
        raise ValueError('source road/profile/evidence IDs disagree')
    rows = []
    for id, r in roads.items():
        measured_length = r['length_m']
        if abs(measured_length-profiles[id]['length_m'])>.01 or r['width_m']!=lines[id]['width']:
            raise ValueError(f'inconsistent source length/width: {id}')
        stages = sorted(staged.get(id, []),key=lambda x:x['s_m'][0])
        spans = []
        for entry in stages:
            a,b=entry['s_m']
            if not (0<=a<b<=measured_length) or (spans and spans[-1][1]>a):
                raise ValueError(f'bad staged intervals on {id}')
            if 'evidence' not in entry or entry.get('status') != 'isolated_native_preview':
                raise ValueError('only documented held native surfaces can be counted')
            spans.append(entry['s_m'])
        metres=round(sum(b-a for a,b in spans),3)
        holds=[[x['from_m'],x['to_m']] for x in r['sections'] if x['type']=='hold']
        rows.append({'id':id,'name':r['name'],'length_m':measured_length,'width_m':r['width_m'],
                     'nominal_survey_max_longitudinal_grade_pct':profiles[id]['max_sampled_longitudinal_grade_pct'],
                     'built_held_m':metres,'stage':stages,'not_staged_intervals_m':list(subtract(measured_length,spans)),
                     'survey_hold_intervals_m': holds,'planned_junction_ids':checks[id],
                     'crossing_reservations':crossing[id],
                     'road_edges_opened':0,'planned_alignment_xz':lines[id]['points'],
                     'profile_stations_m_x_z_y':profiles[id]['stations_m_x_z_y']})
    total=round(sum(r['length_m'] for r in rows),3)
    built=round(sum(r['built_held_m'] for r in rows),3)
    out={'scope':'R7.2 road-layout review, private staged road geometry only',
         'release_status':'No interconnected road network, live traffic, or crossings approved',
         'survey_sha256':{f:hashlib.sha256((src/f).read_bytes()).hexdigest() for f in names},
         'roads':rows,'land_polygon_xz':plan['land_polygon'],'envelope_xz':plan['envelope'],
         'totals':{'road_count':len(roads),'survey_centreline_m':total,'staged_held_centreline_m':built,'not_staged_m':round(total-built,3),
                   'staged_different_roads':sum(bool(r['stage']) for r in rows),'staged_isolated_spans':sum(len(r['stage']) for r in rows),
                   'planned_junction_count':len(traffic['junctions']),'planned_crossing_count':len(traffic['physical_crossing_candidates']),
                   'opened_junctions':0,'opened_crossings':0},
         'junctions':traffic['junctions'],'crossings':traffic['physical_crossing_candidates'],
         'paired_crossing_constraints':traffic['nearby_crossing_pairs'],
         'terminal_turning_holds':traffic['terminal_roads'],'apron_connection_reservations':revise['vehicle_apron_connectors'],
         'yard_and_segment_constraints':revise['other_corrections'],
         'waste_collection_notes':integration['waste_collection_register'],
         'next_work':['Build missing corridors without infringing surveyed holds',
           'Survey junction geometry as one cut, followed by tracked clearance-through-turn and pedestrian protection tests',
           'Complete protected crossings and grade transitions independently of road decoration',
           'Repeat native wheel, cap, terminal and swept-envelope tests before considering an opening'],
         'limits':['Length is plan chainage, not project completion percentage',
                   'Plans and centreline adjacency do not certify route connectivity',
                   'Legacy and prototype meshes are not counted as staged verified road']}
    ns.output_json.write_text(json.dumps(out,indent=2)+'\n')
    print(json.dumps(out['totals']))


if __name__=='__main__':
    main()
