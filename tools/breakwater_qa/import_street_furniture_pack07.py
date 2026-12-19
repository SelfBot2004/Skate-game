"""Repack two CC0 Pack 07 models as standalone GLBs; no external texture reads."""
import argparse
import hashlib
import io
import json
import struct
import zipfile
from pathlib import Path

from PIL import Image


def align(data, pad_byte):
    return data + pad_byte * (-len(data) % 4)


def glb(z, model):
    root=f"models/{model}"
    source=f"{root}/{model}_4k.gltf"
    doc=json.loads(z.read(source))
    if len(doc["buffers"])!=1:
        raise ValueError("Expected one geometry buffer")
    body=bytearray(align(z.read(f'{root}/{doc["buffers"][0]["uri"]}'),b"\0"))
    for image in doc["images"]:
        p=f'{root}/{image.pop("uri")}'
        with Image.open(io.BytesIO(z.read(p))) as orig:
            im=orig.convert("RGB")
            im.thumbnail((512,512), Image.Resampling.LANCZOS)
            buf=io.BytesIO()
            im.save(buf,format="JPEG",quality=80,optimize=True,subsampling=0)
        texture=buf.getvalue()
        image["bufferView"]=len(doc["bufferViews"])
        image["mimeType"]="image/jpeg"
        doc["bufferViews"].append({"buffer":0,"byteOffset":len(body),"byteLength":len(texture)})
        body.extend(align(texture,b"\0"))
    if model=="metal_trash_can":
        # Re-use the original clean variant only, with its matching lid installed.
        # The source file shows the lid/variant pieces spread on a turnaround.
        doc["scenes"][doc.get("scene",0)]["nodes"]=[0,1,2,3]
        for i in (0,2,3):doc["nodes"][i]["translation"][0]-=.5
        doc["nodes"][1].pop("rotation",None)
        doc["nodes"][1]["translation"]=[0,.899,0]
        # Orphan source nodes are not imported or instantiated as props.
    doc["buffers"]=[{"byteLength":len(body)}]
    meta=align(json.dumps(doc,separators=(",",":")).encode(),b" ")
    return (struct.pack("<4sII",b"glTF",2,28+len(meta)+len(body))
            +struct.pack("<I4s",len(meta),b"JSON")+meta
            +struct.pack("<I4s",len(body),b"BIN\0")+body)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("pack",type=Path)
    p.add_argument("output_directory",type=Path)
    args=p.parse_args()
    args.output_directory.mkdir(parents=True,exist_ok=True)
    with zipfile.ZipFile(args.pack) as z:
        for model in ("street_lamp_01","metal_trash_can"):
            body=glb(z,model)
            output=args.output_directory/(model.replace("_","-")+".glb")
            output.write_bytes(body)
            print(output, len(body), hashlib.sha256(body).hexdigest())


if __name__=="__main__":
    main()
