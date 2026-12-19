"""Create selected marine utility models from the user-provided licensed Pack06."""
import argparse
from copy import deepcopy
import hashlib
import io
import json
from pathlib import Path
import struct
from zipfile import ZipFile

from PIL import Image

CHOICES = {
    "pack06-wall-flood-light": ("flood_lights", [61,62], (2.,1.5,0.)),
}


def digest(data):
    return hashlib.sha256(data).hexdigest()


def adapt(z, key, selected, anchor):
    root = "models/"+key+"/"
    source = z.read(root+"ASSET_SOURCE.json")
    notice = json.loads(source)
    confirmed = {x["path"]:x["sha256"] for x in notice["files"]}

    def extract(relative):
        name = root+relative
        bytes_ = z.read(name)
        if digest(bytes_) != confirmed[name]:
            raise ValueError("Source hash mismatch: "+name)
        return bytes_

    j = json.loads(extract(key+"_4k.gltf"))
    if notice["license"] != "CC0-1.0" or len(j["buffers"]) != 1:
        raise ValueError("Unexpected source notice or GLTF storage")
    original = extract(j["buffers"][0]["uri"])
    if j.get("extensionsRequired"):
        raise ValueError("Unsupported source extension")
    out = {"asset":{"version":"2.0","generator":"SkateLab marine utility compact variant"},
           "scene":0,"scenes":[{"nodes":[]}],"nodes":[],"meshes":[],"accessors":[],
           "bufferViews":[],"materials":[],"textures":[],"images":[]}
    buf = bytearray()
    indices = {}
    used_sources = set()
    if "samplers" in j: out["samplers"] = deepcopy(j["samplers"])

    def store(blob, properties):
        while len(buf)%4: buf.append(0)
        k=len(out["bufferViews"])
        out["bufferViews"].append(dict(properties,buffer=0,byteOffset=len(buf),byteLength=len(blob)))
        buf.extend(blob)
        return k

    def mapped(table, old):
        k=(table,old)
        if k in indices:return indices[k]
        src=deepcopy(j[table][old])
        if table=="bufferViews":
            at=src.get("byteOffset",0)
            n=src.pop("byteLength")
            blob=original[at:at+n]
            if len(blob)!=n:raise ValueError("Broken source buffer view")
            idx=store(blob,{k:v for k,v in src.items() if k not in {"buffer","byteOffset"}})
            indices[k]=idx
            return idx
        if table=="accessors":
            if "sparse" in src:raise ValueError("Sparse source accessor not supported")
            src["bufferView"]=mapped("bufferViews",src["bufferView"])
        elif table=="images":
            uri=src.pop("uri")
            raw=extract(uri)
            used_sources.add(uri)
            with Image.open(io.BytesIO(raw)) as im:
                im=im.convert("RGB")
                im.thumbnail((384,384),Image.Resampling.LANCZOS)
                dest=io.BytesIO()
                im.save(dest,format="JPEG",quality=87,subsampling=0)
                src["bufferView"]=store(dest.getvalue(),{})
                src["mimeType"]="image/jpeg"
        elif table=="textures":
            src["source"]=mapped("images",src["source"])
        elif table=="materials":
            for group in (src,src.get("pbrMetallicRoughness",{})):
                for name,value in group.items():
                    if name.endswith("Texture"):
                        value["index"]=mapped("textures",value["index"])
        elif table=="meshes":
            for p in src["primitives"]:
                p["attributes"]={key:mapped("accessors",item) for key,item in p["attributes"].items()}
                p["indices"]=mapped("accessors",p["indices"])
                if "material" in p:p["material"]=mapped("materials",p["material"])
        elif table=="nodes":
            if set(src)&{"children","matrix","camera","skin"}:
                raise ValueError("Unexpected hierarchy on selected source node")
            src["mesh"]=mapped("meshes",src["mesh"])
            src["translation"]=[x-y for x,y in zip(src.get("translation",[0.,0.,0.]),anchor)]
        n=len(out[table])
        out[table].append(src)
        indices[k]=n
        return n

    out["scenes"][0]["nodes"]=[mapped("nodes",n) for n in selected]
    while len(buf)%4:buf.append(0)
    out["buffers"]=[{"byteLength":len(buf)}]
    jbytes=json.dumps(out,separators=(",",":")).encode()
    jbytes+=b" "*(-len(jbytes)%4)
    asset=struct.pack("<4sII",b"glTF",2,28+len(jbytes)+len(buf))
    asset+=struct.pack("<I4s",len(jbytes),b"JSON")+jbytes
    asset+=struct.pack("<I4s",len(buf),b"BIN\0")+buf
    return source,asset,{"source":notice["source"],"selected_source_nodes":selected,
         "preserved_meshes":len(out["meshes"]),"textures":sorted(used_sources),
         "sha256":digest(asset),"bytes":len(asset)}


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("pack06",type=Path)
    p.add_argument("output",type=Path)
    a=p.parse_args()
    a.output.mkdir(parents=True,exist_ok=True)
    manifest={}
    with ZipFile(a.pack06) as z:
        for name,args in CHOICES.items():
            n,buffer,manifest[name]=adapt(z,*args)
            (a.output/(name+"-SOURCE.json")).write_bytes(n)
            (a.output/(name+".glb")).write_bytes(buffer)
    (a.output/"Pack06WallFlood-CONVERSION.json").write_text(json.dumps(manifest,indent=2)+"\n")


if __name__=="__main__":
    main()
