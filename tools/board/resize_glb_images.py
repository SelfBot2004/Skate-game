"""Downsize embedded PNG textures without changing board geometry or UVs."""
import io, json, struct, sys
from PIL import Image
src, dst = sys.argv[1:3]
raw = open(src, 'rb').read()
n = struct.unpack_from('<I', raw, 12)[0]
g = json.loads(raw[20:20+n])
b = raw[28+n:]
images = {i['bufferView'] for i in g.get('images',[]) if i.get('mimeType')=='image/png' and 'bufferView' in i}
out = bytearray()
for index,v in enumerate(g['bufferViews']):
    start=v.get('byteOffset',0)
    content=b[start:start+v['byteLength']]
    if index in images:
        tex=Image.open(io.BytesIO(content)).convert('RGB')
        tex.thumbnail((512,512),Image.Resampling.LANCZOS)
        result=io.BytesIO()
        tex.save(result,format='PNG',optimize=True)
        content=result.getvalue()
    out.extend(b'\0'*(-len(out)%4))
    v['byteOffset']=len(out)
    v['byteLength']=len(content)
    out.extend(content)
out.extend(b'\0'*(-len(out)%4))
g['buffers'][0]['byteLength']=len(out)
j=json.dumps(g,separators=(',',':')).encode()
j+=b' '*(-len(j)%4)
with open(dst,'wb') as f:
    f.write(struct.pack('<4sII',b'glTF',2,28+len(j)+len(out)))
    f.write(struct.pack('<I4s',len(j),b'JSON'));f.write(j)
    f.write(struct.pack('<I4s',len(out),b'BIN\0'));f.write(out)
