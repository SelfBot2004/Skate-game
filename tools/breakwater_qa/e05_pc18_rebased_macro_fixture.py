import json
from pathlib import Path
from fractions import Fraction
from struct import pack,unpack
from e05_pc18_approach_grade import make
from e05_pc18_shared_sidewalk import p32, oriented
A=(-60.,85.,.5199999809265137)
W=(-64.052734375,84.169921875,.5341699048876762)
H=(-60.,84.1796875,.5227890466339886)
E=(-59.9609375,84.1796875,.5226952964439988)
C=(-60.,80.,.5370000004768372)
P=(-65.,85.,.5339999794960022)
Q=A
R=(-55.,80.,.5249999761581421)
outer=[W,H,E]
tracks=json.loads(Path('docs/breakwater-docks/qa/e05-pc18-approach-bounds.json').read_text())['sides']['negative']['tracks']
inner=[p32(make(t,.10)(1.58)) for t in tracks]
i=j=0;faces=[]
while i+1<len(inner) or j+1<len(outer):
    if j+1==len(outer) or (i+1<len(inner) and inner[i+1][0]<outer[j+1][0]):
        faces.append(oriented((inner[i],inner[i+1],outer[j])))
        i+=1
    else:
        faces.append(oriented((inner[i],outer[j+1],outer[j])))
        j+=1
assert len(faces)==72
def xyz(p):return [p[0],p[2],p[1]]
def local(p):
    f=[Fraction(x)-Fraction(a) for x,a in zip(p,A)]
    assert all(Fraction(unpack('<f',pack('<f',float(x)))[0])==x for x in f)
    return xyz([float(x) for x in f])
def ts(t,conv):return [[conv(p) for p in z] for z in t]
d={'anchor':xyz(A),'before':ts([(P,C,Q),(C,R,Q)],xyz),'parent_local':ts([(P,C,Q),(C,R,Q)],local),'outside':ts([(W,C,H),(H,C,E)],local),'collar':ts(faces,local),'outer':list(map(local,outer))}
print(json.dumps(d,separators=(',',':'),sort_keys=True))
