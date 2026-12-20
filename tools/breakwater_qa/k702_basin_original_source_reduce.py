"""Extract exact local endpoint handoffs from original K7-02 Godot hosts."""
import argparse
from collections import Counter
from hashlib import sha256
import json
from pathlib import Path
import struct


def f32(x):
    return struct.unpack('<f', struct.pack('<f', x))[0]


def stable_hash(obj):
    return sha256(json.dumps(obj, separators=(',', ':'), sort_keys=True).encode()).hexdigest()


def reduce(raw):
    host = 'res://examples/breakwater_r74/k702_promenade/K702PromenadeQA.tscn'
    owner = 'K702BasinPromenade'
    cap0, cap1 = owner+'StartHold', owner+'EndHold'
    ids = raw['old_cap_ids']
    assert raw['host'] == host and len(ids) == len(set(ids)) == 96
    assert set(raw['all_cap_boxes']) == set(ids)
    assert all(len(row['boxes']) and row['collision_layer'] == 1
               for row in raw['all_cap_boxes'].values())
    assert not raw['overlapping_old_native_road_cuts']
    assert len(raw['native_floor_witnesses']) == 132
    assert raw['fade_ordinals'] == list(range(285,289))
    cuts = raw['cuts'][owner]
    assert len(cuts) == 289
    hard_x = f32(cuts[285][0][0])
    assert hard_x == -252.363006591796875
    local_parts = {}
    for name, data in raw['parts'].items():
        selected = [row for row in data['faces_world_xyz']
                    if min(f32(p[0]) for p in row[1:]) <= hard_x+1
                    and max(f32(p[0]) for p in row[1:]) >= hard_x-.50]
        local_parts[name] = {**data, 'faces_world_xyz': selected}
    decks = local_parts[owner+'Pavement']['faces_world_xyz']
    ring = sorted(set(tuple(f32(component) for component in p)
                      for row in decks for p in row[1:] if f32(p[0]) == hard_x), key=lambda p:p[2])
    assert len(ring) == 3 and ring[1][2] == 342.084991455078125 and (ring[0][2], ring[-1][2]) == (340.25,343.75)
    macro = raw['macro']
    assert len(macro['faces_world_xyz']) == 75
    hits = raw['native_floor_witnesses']
    by_owner = dict(sorted(Counter(row['hit'].get('owner','MISS').rsplit('/',1)[-1] for row in hits).items()))
    return {'scope':'original basin host only, no candidate cut or collision change',
            'host':host, 'engine':'4.8.stable.official.6b1d9928d', 'fixed_fps':60,
            'end_hard_ring_x_m':hard_x, 'end_hard_deck_vertices_f32':ring,
            'source_parts_local':local_parts,
            'retained_hard_last_cut':dict(ordinal=284,verts=cuts[284]),
            'literal_fade_cuts':[{ 'ordinal':i,'verts':cuts[i]} for i in raw['fade_ordinals']],
            'local_macro_collision':macro, 'macro_box_xz':raw['macro_box_xz'],
            'all_96_old_cap_ids':ids, 'all_96_cap_boxes_sha256':stable_hash(raw['all_cap_boxes']),
            'original_basin_cap_rows':raw['cap_rows'],
            'original_basin_physical_cap_boxes':{k:raw['all_cap_boxes'][k] for k in (cap0,cap1)},
            'floor_rays':len(hits), 'floor_rays_sha256':stable_hash(hits), 'first_hit_counts':by_owner,
            'no_local_road_cut_overlap':True, 'candidate_mounted':False, 'route_opened':False}


def reduce_corridor(raw):
    assert raw['host'] == 'res://examples/breakwater_r74/survey_capped_walk/K702InteriorJoinClosedQA.tscn'
    assert raw['hard_x_m'] == -248.75 and raw['existing_endwall_triangles'] == 12
    faces = raw['local_owner']['faces_world_xyz']
    local = raw['local_owner']
    local['terminal_incident_triangles'] = sum(any(p[0] == raw['hard_x_m'] for p in t[1:]) for t in faces)
    local['faces_world_xyz'] = [t for t in faces if min(p[0] for p in t[1:]) <= raw['hard_x_m']+.50]
    assert local['terminal_incident_triangles'] == 32
    assert len(raw['24_named_panel_hits']) == 24 and len(raw['80_original_road_holds']) == 80
    assert sum(raw['floor_first_hit_counts'].values()) == 99
    raw['engine'] = '4.8.stable.official.6b1d9928d'
    return raw


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('raw', type=Path)
    ap.add_argument('--corridor', action='store_true')
    args = ap.parse_args()
    reduce_ = reduce_corridor if args.corridor else reduce
    print(json.dumps(reduce_(json.loads(args.raw.read_text())),separators=(',',':')))
