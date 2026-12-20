"""J16 held positive toe/walk/verge height proposal from captured faces."""
import argparse
import json
import math
from pathlib import Path
import struct

from e03_west_footprint import union
from j16_p71d_positive_footway_emit import established
from next_road_spans import polygon


def f32(n):
    return struct.unpack('<f',struct.pack('<f',n))[0]


def audit(r, include_faces=False):
    assert r['checks_failed']==0 and not r['failures']
    old=r['fade']['faces']
    ranges={'curb_nontravel':(3.,3.16),'footway':(3.16,4.96),'verge_nontravel':(4.96,5.61)}
    def select(low,high):
        return [t for t in old if all(f32(low)<=v['su'][1]<=f32(high) for v in t['vertices'])]
    bands={k:select(*uv) for k,uv in ranges.items()}
    assert [len(bands[k]) for k in ranges]==[20,10,10]
    original={}
    for rows in bands.values():
        for t in rows:
            for v in t['vertices']:
                p=tuple(v['su'])
                q=tuple(v['xyz'])
                assert p not in original or original[p]==q
                original[p]=q

    def y(s,u):
        if s==15.5 or u in [f32(3.),f32(5.61)]:
            return original[s,u][1]
        return f32(established(s,max(3.16,u)))

    def point(v):
        s,u=v['su']
        x,_,z=v['xyz']
        return [x,y(s,u),z]

    def xz(rows):
        return union([[(p[0],p[2]) for p in t] for t in rows])

    def grade(face):
        a,b,c=face
        p,q=([v-u for u,v in zip(a,t)] for t in (b,c))
        x,ny,z=[p[(i+1)%3]*q[(i+2)%3]-p[(i+2)%3]*q[(i+1)%3] for i in range(3)]
        assert ny
        return math.hypot(x,z)/abs(ny)

    station=[14.25+i*.25 for i in range(6)]
    upper=[original[s,f32(3.16)] for s in station]
    frozen=max(abs(b[1]-a[1])/math.hypot(b[0]-a[0],b[2]-a[2]) for a,b in zip(upper,upper[1:]))
    rise=[y(s,f32(3.16))-y(s,f32(3.)) for s in station]
    assert min(rise)>0 and max(rise)==rise[-1] and frozen>.053
    panel=polygon(r['cap']['footprint'])
    outputs={}
    new_bands={}
    assert r['cap']['retained_bidirectional_hits']==10
    for key,rows in bands.items():
        emitted=[[point(v) for v in t['vertices']] for t in rows]
        footprint=xz(emitted)
        old_footprint=xz([[v['xyz'] for v in t['vertices']] for t in rows])
        assert footprint.SymDifference(old_footprint).GetArea()==0
        assert footprint.Intersection(panel).GetArea()==0
        change={tuple(v['su']) for t in rows for v in t['vertices'] if point(v)!=v['xyz']}
        assert not any(s==15.5 or u in [f32(3.),f32(5.61)] for s,u in change)
        outputs[key]=dict(faces=len(rows),changed_Y_vertices=len(change),footprint_m2=footprint.GetArea(),
                          peak_resultant_ratio=max(map(grade,emitted)),cap_overlap_m2=0.)
        if include_faces:
            new_bands[key]=[dict(face_index=t['face_index'],xyz=f) for t,f in zip(rows,emitted)]
    assert outputs['footway']['peak_resultant_ratio']<.053
    report=dict(scope='HELD_LOCAL_LITERAL_XZ_CURB_REPLACEMENT_DESIGN_NOT_MOUNTED',
                retaining_all_toe_upper_vertices_peak_ratio=frozen,
                proposals=outputs,curb_raised_bevel_mm=[1000*v for v in rise],
                kept_hard_side_vertices=6,kept_terminal_pins=5,kept_outer_verge_vertices=6,
                old_cap_hits=r['cap']['retained_bidirectional_hits'])
    if include_faces:
        report['diagnostic_face_replacements_only']=new_bands
    return report


if __name__=='__main__':
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument('capture',type=Path)
    cli.add_argument('--xyz',action='store_true')
    a=cli.parse_args()
    print(json.dumps(audit(json.loads(a.capture.read_text()),a.xyz),indent=2))
