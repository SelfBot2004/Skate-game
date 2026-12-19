#!/usr/bin/env python3
"""Compare B10/Y08 design controls against the supplied R7.1 pack and registered overlays."""
import argparse
import hashlib
import json
import zipfile
from pathlib import Path

MASTER = 'Breakwater_Docks_Masterplan_R7_1.json'
LEVELS = 'Breakwater_Docks_R7_1_Terrain_and_Levels.json'
PARKING = 'Breakwater_Docks_R7_1_Building_Parking_Register.json'
R72 = 'R7_2_Traffic_and_Detail_Register.json'
R73 = 'R7_3_Whole_Map_Corrections.json'
R74 = 'R7_4_Integration_and_Stunt_Register.json'


def find(rows, key, value):
    matching = [r for r in rows if r.get(key) == value]
    if len(matching) != 1:
        raise ValueError(f'Expected one {key}={value!r}; found {len(matching)}')
    return matching[0]


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('registers', type=Path)
    p.add_argument('supplied', type=Path, help='Original R7.1 masterplan ZIP from Library')
    p.add_argument('out', type=Path)
    args = p.parse_args()
    raw = {name: (args.registers / name).read_bytes() for name in (MASTER, LEVELS, PARKING, R72, R73, R74)}
    docs = {name: json.loads(data) for name, data in raw.items()}
    with zipfile.ZipFile(args.supplied) as supplied:
        for name in (MASTER, LEVELS, PARKING):
            if json.loads(supplied.read(name)) != docs[name]:
                raise ValueError(f'{name} differs semantically from supplied original')
    master, levels = docs[MASTER], docs[LEVELS]
    b, y, access = (find(master['items'], 'id', key) for key in ('B10', 'Y08', 'ACC-B10'))
    floor = find(levels['building_platforms'], 'building', 'B10')
    crossing = find(docs[R72]['physical_crossing_candidates'], 'id', 'PC37')
    r73 = docs[R73]['other_corrections']['Y08']
    crossing_controls = ['hold' in crossing['status'].lower(), crossing['routes'] == ['ACC-B10'],
                         crossing['road'] == 'N02']
    if not all(crossing_controls):
        raise ValueError('PC37 is no longer the expected held crossing')
    if not ('hold' in r73 and 'no queue across N02' in r73):
        raise ValueError('Y08 route hold changed; re-review scope')
    if floor['door_xz'] != access['points'][0] or floor['door_xz'][0] != b['bounds'][2]:
        raise ValueError('Door no longer matches east face and ACC-B10')
    report = {
        'status': 'source-registers-verified; no geometry, access or freight certification implied',
        'supplied_zip_sha256': hashlib.sha256(args.supplied.read_bytes()).hexdigest(),
        'registered_files_sha256': {k: hashlib.sha256(v).hexdigest() for k,v in raw.items()},
        'supplied_registers_semantically_identical': [MASTER, LEVELS, PARKING],
        'B10': {'bounds_xz_m': b['bounds'], 'office_architecture': b['architecture'],
                'platform': floor, 'parking_assignment': b['r7_parking_and_service']['parking_assignment']},
        'ACC-B10': {'points_xz_m': access['points'], 'nominal_width_m': access['width'],
                    'status': access['status']},
        'Y08': {'bounds_xz_m': y['bounds'], 'reservation': r73},
        'PC37': crossing,
        'restrictions': ['no live traffic', 'no public cut-through', 'no new parking access',
                         'no certification of swept paths, accessibility or drainage'],
    }
    args.out.write_text(json.dumps(report, indent=2) + '\n')


if __name__ == '__main__':
    main()
