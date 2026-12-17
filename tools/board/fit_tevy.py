"""Bake the CC0 Tevy LOD1 mesh for SkateLab's existing board coordinate system."""
import collections
import json
import math
import struct
import sys

src, dest = sys.argv[1:3]
raw = open(src, 'rb').read()
size = struct.unpack_from('<I', raw, 12)[0]
g = json.loads(raw[20:20+size])
buf = bytearray(raw[28+size:])
TY = {5121:'B', 5123:'H', 5125:'I', 5126:'f'}
NC = {'SCALAR':1,'VEC2':2,'VEC3':3}
def read(i):
    a = g['accessors'][i]
    v = g['bufferViews'][a['bufferView']]
    fmt = '<' + TY[a['componentType']]*NC[a['type']]
    n = struct.calcsize(fmt)
    start = v.get('byteOffset',0)+a.get('byteOffset',0)
    return [struct.unpack_from(fmt,buf,start+k*v.get('byteStride',n)) for k in range(a['count'])]
def put(rows, kind, comp=5126, bounds=False):
    while len(buf)%4: buf.append(0)
    start=len(buf)
    fmt='<'+TY[comp]*NC[kind]
    for r in rows: buf.extend(struct.pack(fmt,*r))
    view=len(g['bufferViews'])
    g['bufferViews'].append(dict(buffer=0,byteOffset=start,byteLength=len(buf)-start))
    out=dict(bufferView=view,componentType=comp,count=len(rows),type=kind)
    if bounds:
        out.update(min=[min(r[k] for r in rows) for k in range(3)],max=[max(r[k] for r in rows) for k in range(3)])
    g['accessors'].append(out)
    return len(g['accessors'])-1
mesh=g['meshes'][0]
p=mesh['primitives'][0]
P=read(p['attributes']['POSITION']); N=read(p['attributes']['NORMAL']); U=read(p['attributes']['TEXCOORD_0'])
I=[i[0] for i in read(p['indices'])]
parents=list(range(len(P)))
def find(x):
    while parents[x]!=x:
        parents[x]=parents[parents[x]]
        x=parents[x]
    return x
weld={}
for i, v in enumerate(P):
    parents[i]=weld.setdefault(tuple(round(w,4) for w in v),i)
for i in range(0,len(I),3):
    x,y,z=map(find,I[i:i+3])
    parents[y]=x
    parents[z]=x
parts=collections.defaultdict(list)
for i in range(0,len(I),3):
    parts[find(I[i])].append(I[i:i+3])
shell=max(parts.values(),key=len)
assert len(shell)==2032
groups=collections.defaultdict(list)
for tri in shell:
    v=sum(N[k][1] for k in tri)/3
    groups['DeckTop' if v>.45 else 'DeckBottom' if v<-.45 else 'DeckEdge'].extend(tri)
assert sum(map(len,groups.values()))==2032*3
root=next(n for n in g['nodes'] if n['name']=='skateboard')
orig=g['nodes'][root['children'][0]]
root['children'].remove(0)
def fit(i):
    x,y,z=P[i]
    # Measured centerline rise of the original maple shell. Remove the
    # exaggerated imported rise from the stance area, then put back a
    # smaller transition which starts outside most of the foot contact.
    profile=[(0,0),(.5,0),(.55,.0016),(.60,.0083),(.65,.0194),(.70,.0340),
             (.75,.0504),(.80,.0676),(.85,.0855),(.90,.1037),(.95,.1222),(.98,.1333),(1,.1473)]
    u=abs(z)
    rise=0.
    for (a,b),(c,d) in zip(profile,profile[1:]):
        if u<=c:
            rise=b+(d-b)*(u-a)/(c-a)
            break
    cross=x*x*.417
    relative=max(0.,min(1.,(y-rise+.0144-cross)/.0297))
    kick=max(0.,min(1.,(u-.77)/.23))
    kick=kick*kick*(3.-2.*kick)*.015
    # Preserve the deck reference at the center and leave up to 3 mm of
    # real concave across the otherwise predictable stance surface.
    return (x*(.14/.251503050327301),.020 + relative*.015 + .003*(x/.252)**2 + kick,z*.425)
for k, index in groups.items():
    unique=list(dict.fromkeys(index))
    remap={v:i for i,v in enumerate(unique)}
    a=dict(POSITION=put([fit(i) for i in unique],'VEC3',bounds=True),
           NORMAL=put([N[i] for i in unique],'VEC3'),
           TEXCOORD_0=put([U[i] for i in unique],'VEC2'))
    prim=dict(attributes=a,indices=put([(remap[i],) for i in index],'SCALAR',5123),material=0)
    root['children'].append(len(g['nodes']))
    g['nodes'].append(dict(name=k,mesh=len(g['meshes'])))
    g['meshes'].append(dict(name=k,primitives=[prim]))
# Keep the assembly hierarchy. Enlarge wheelbase independently to align with
# the existing truck contact points used by the 50-50 replay fixtures.
for n in g['nodes']:
    if n['name'] in ('skateboard_truck_F','skateboard_truck_R'):
        t=n['translation']
        t[1] -= .104
        t[2] = math.copysign(.317,t[2])
        n['scale']=[1.22,1.0,1.0]
        # Extend the upper cast mounting hardware towards the thinner wood,
        # while retaining the wheel and hanger geometry at their fitted heights.
        sign=1. if n['name'].endswith('_F') else -1.
        f=next(g['nodes'][i] for i in n['children'] if g['nodes'][i]['name'].endswith('_fittings'))
        scale=f['scale'][0]
        c=math.sqrt(.5)
        for primitive in g['meshes'][f['mesh']]['primitives']:
            positions=read(primitive['attributes']['POSITION'])
            new=[]
            for x,y,z in positions:
                node_y=f['translation'][1]+scale*y
                node_z=f['translation'][2]+scale*z
                world_y=t[1]+c*(node_y-sign*node_z)
                blend=max(0.,min(1.,(world_y+.064)/.041))
                dy=.044*blend
                new.append((x,y+c*dy/scale,z-sign*c*dy/scale))
            primitive['attributes']['POSITION']=put(new,'VEC3',bounds=True)
# Remove unreferenced source nodes/meshes/buffer views in a subsequent write.
g['buffers'][0]['byteLength']=len(buf)
js=json.dumps(g,separators=(',',':')).encode()
js+=b' '*(-len(js)%4)
buf+=b'\0'*(-len(buf)%4)
with open(dest,'wb') as f:
    f.write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(buf)))
    f.write(struct.pack('<I4s',len(js),b'JSON')); f.write(js)
    f.write(struct.pack('<I4s',len(buf),b'BIN\0')); f.write(buf)
