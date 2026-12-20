"""Determine if the lower local collar can use exact original packed edge pins."""
from fractions import Fraction
import json
import math
import struct

from n04_va_y04_s81_relocated_rim import QA


def grid(xyz):
    def lattice(v, exponent):
        packed=struct.unpack("f",struct.pack("f",v))[0]
        n=Fraction(packed)*(2**exponent)
        assert n.denominator==1
        return n.numerator
    # Every X in [-85,-80.38] has the same IEEE754 binary32 spacing 2^-17.
    # Every Z in [220.19,220.47] has spacing 2^-16.
    return lattice(xyz[0],17),lattice(xyz[2],16)


def run():
    raw=json.loads((QA/"n04-va-y04-s81-lower-gap.json").read_text())
    a,t,b=[grid(raw[k]) for k in ("original_shared_a_xyz","t_vertex_xyz","original_shared_b_xyz")]
    collar=(-80.95,-80.625)
    rows=[]
    for edge,p,q in (("A-B",a,b),("A-T",a,t),("T-B",t,b)):
        delta=tuple(v-u for u,v in zip(p,q))
        d=math.gcd(*delta)
        step=tuple(v//d for v in delta)
        interior=[tuple((v+j*w)/2**s for v,w,s in zip(p,step,(17,16))) for j in range(1,d)]
        local=[pt for pt in interior if collar[0]<=pt[0]<=collar[1]]
        rows.append(dict(edge=edge,delta_grid=delta,gcd=d,interior_pts=interior,collar_pts=local))
    assert not any(r["collar_pts"] for r in rows)
    return dict(scope="EXACT_BINARY32_LATTICE_NOT_COLLISION",credit_m=0,collar_x=collar,edges=rows)


if __name__=="__main__":
    print(json.dumps(run(),indent=2))
