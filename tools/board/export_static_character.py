"""Export an approved vertex-coloured authoring mesh as a static GLB."""
import json, struct, sys
src,dst=sys.argv[1:3]
with open(src,encoding='utf-8') as f: model=json.load(f)
buf=bytearray()
views=[]
access=[]
def add(values, fmt, target, kind, length, bounds=False):
    number=len(views)
    while len(buf)%4: buf.append(0)
    offset=len(buf)
    for value in values: buf.extend(struct.pack(fmt,*value))
    views.append(dict(buffer=0,byteOffset=offset,byteLength=len(buf)-offset,target=target))
    a=dict(bufferView=number,componentType=5126 if fmt.endswith('f') else 5123,count=len(values),type=kind)
    if bounds:
        a['min']=[min(x[i] for x in values) for i in range(length)]
        a['max']=[max(x[i] for x in values) for i in range(length)]
    access.append(a)
    return number
vertices=add(model['positions'],'<fff',34962,'VEC3',3,True)
normals=add(model['normals'],'<fff',34962,'VEC3',3)
colors=add(model['colors'],'<ffff',34962,'VEC4',4)
# Godot-authored triangles are clockwise, glTF uses counterclockwise.
source=model['indices']
ids=[]
for i in range(0,len(source),3): ids.extend((source[i],source[i+2],source[i+1]))
indices=add([(i,) for i in ids],'<H',34963,'SCALAR',1)
buf+=b'\0'*(-len(buf)%4)
layout=dict(asset={'version':'2.0','generator':'SkateLab static mesh export'},scenes=[{'nodes':[0]}],scene=0,
    nodes=[{'mesh':0,'name':'AthleticSkaterStatic'}],
    meshes=[{'primitives':[{'attributes':{'POSITION':vertices,'NORMAL':normals,'COLOR_0':colors},'indices':indices,'material':0}]}],
    materials=[{'doubleSided':True,'pbrMetallicRoughness':{'metallicFactor':0.0,'roughnessFactor':.85}}],
    buffers=[{'byteLength':len(buf)}],bufferViews=views,accessors=access)
j=json.dumps(layout,separators=(',',':')).encode()
j+=b' '*(-len(j)%4)
with open(dst,'wb') as f:
    f.write(struct.pack('<4sII',b'glTF',2,28+len(j)+len(buf)))
    f.write(struct.pack('<I4s',len(j),b'JSON'));f.write(j)
    f.write(struct.pack('<I4s',len(buf),b'BIN\0'));f.write(buf)
