"""Build exact known-owner compact Godot probes from the archived native rays."""
import argparse,base64,hashlib,json,math,zlib
from pathlib import Path
from osgeo import ogr
from w402_east_actual_macro_audit import f32,from_xyz
from w402_lower_extension_screen import union

def run(archived,candidate,mouth):
    raw=zlib.decompress(base64.b85decode(archived['payload']))
    assert len(raw)==archived['bytes'] and hashlib.sha256(raw).hexdigest()==archived['sha256']
    n=json.loads(raw)
    untouched=union([from_xyz(f['xyz']) for f in n['baseline_macro_native_faces'] if f['native_face_index'] not in (19074,19075,19678,19679,19680,19681,19682)])
    retained=union([from_xyz(f) for f in candidate['retained_terrain_xyz']])
    ramp=union([from_xyz(f) for f in mouth['candidate_faces']])
    ring_corner=set(tuple(f32(w) for w in (q["xyz"][0],q["xyz"][2])) for q in mouth['outer_ring'])
    lip_corners={tuple(f32(w) for w in (v[0],v[2])) for row in (mouth['profile_rows'][0],mouth['profile_rows'][-1]) for v in row}
    owners=(('Untouched',untouched),('WideTerrain',retained),('Mouth',ramp))
    def choices(xz):
        p=ogr.Geometry(ogr.wkbPoint);p.AddPoint_2D(*xz)
        return [key for key,g in owners if g.Distance(p)==0.]
    owner=[]
    for q in n['physical_witnesses']:
        xz=tuple(f32(x) for x in q['xz'])
        hit=choices(xz)
        if xz in ring_corner: expected='EXACT_STEM_SEAM'
        elif xz in lip_corners: expected='EXACT_GUARDED_LIP'
        else: expected=hit[0] if len(hit)==1 else 'EDGE_AMBIGUOUS'
        owner.append(dict(xz=xz,s=q['s'],u=q['u'],old_y=q['actual']['position'][1],expected=expected))
        if expected in ('EXACT_STEM_SEAM','EXACT_GUARDED_LIP'):
            # Deliberately separated rays are not the original baseline and must be
            # checked for unique packed projected owner, not same native face ID.
            x,z=xz
            dx,dz=(.9996876464081228,-.02499219116020307) if expected=='EXACT_STEM_SEAM' else (.02499219116020307,.9996876464081228)
            for sign in (-1.,1.):
                separated=[f32(x+.004*dx*sign),f32(z+.004*dz*sign)]
                hit=choices(separated)
                assert len(hit)==1,(separated,hit)
                owner.append(dict(xz=separated,expected=hit[0]))
    tests=[]
    for side in (0,1):
        rows=[f["xyz"] for f in candidate["wall_xyz"] if f['side']==side]
        # At several named locations on the longer, exposed portion of each riser.
        for i in (2,8,18,30,42,54):
            a,b,c=rows[i]
            p=[(a[k]+b[k]+c[k])/3 for k in range(3)]
            ox=b[2]-a[2];oz=-(b[0]-a[0])
            nrm=math.hypot(ox,oz)
            assert nrm>0
            step=[.025*ox/nrm,0.,.025*oz/nrm]
            tests.append(dict(side=side,a=[x+d for x,d in zip(p,step)],b=[x-d for x,d in zip(p,step)]))
    axis=(.02499219116020307,.9996876464081228)
    def xyz(s,u):
        return [-376+s*axis[0]-u*axis[1],1.90,130+s*axis[1]+u*axis[0]]
    rider=[dict(a=xyz(s,-7.35),b=xyz(s,-1.35)) for s in (14.85,15.75,16.65)]
    return dict(native=n,candidate=candidate,mouth=mouth,observer=owner,wall_witnesses=tests,rider_axes=rider)
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    for k in ('native','candidate','mouth'):p.add_argument(k,type=Path)
    a=p.parse_args()
    print(json.dumps(run(*(json.loads(getattr(a,k).read_text()) for k in ('native','candidate','mouth'))),separators=(',',':')))
