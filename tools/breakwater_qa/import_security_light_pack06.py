"""Repack Pack 06 Poly Haven CC0 security light as a compact standalone GLB."""
import argparse
import hashlib
import io
import json
import struct
import zipfile
from pathlib import Path

from PIL import Image


def pad(data, ch):
    return data + ch * (-len(data) % 4)


def convert(pack):
    root="models/security_light"
    with zipfile.ZipFile(pack) as z:
        scene=json.loads(z.read(f"{root}/security_light_4k.gltf"))
        binary=bytearray(pad(z.read(f'{root}/{scene["buffers"][0]["uri"]}'),b"\0"))
        embedded={}
        for image in scene["images"]:
            uri=image.pop("uri")
            if uri not in embedded:
                with Image.open(io.BytesIO(z.read(f"{root}/{uri}"))) as src:
                    tex=src.convert("RGB")
                    tex.thumbnail((512,512),Image.Resampling.LANCZOS)
                    stream=io.BytesIO()
                    tex.save(stream,format="JPEG",quality=81,optimize=True,subsampling=0)
                data=stream.getvalue()
                embedded[uri]=len(scene["bufferViews"])
                scene["bufferViews"].append(dict(buffer=0,byteOffset=len(binary),byteLength=len(data)))
                binary.extend(pad(data,b"\0"))
            image.update(bufferView=embedded[uri],mimeType="image/jpeg")
    scene["buffers"]=[dict(byteLength=len(binary))]
    text=pad(json.dumps(scene,separators=(",",":")).encode(),b" ")
    return (struct.pack("<4sII",b"glTF",2,28+len(text)+len(binary))
            +struct.pack("<I4s",len(text),b"JSON")+text
            +struct.pack("<I4s",len(binary),b"BIN\0")+binary)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pack",type=Path)
    parser.add_argument("output",type=Path)
    args=parser.parse_args()
    body=convert(args.pack)
    args.output.write_bytes(body)
    print(len(body),hashlib.sha256(body).hexdigest())


if __name__=="__main__":
    main()
