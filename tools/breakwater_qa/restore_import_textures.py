#!/usr/bin/env python3
"""Recover requested Godot import-cache textures from literal tracked GLB buffers."""
import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
from struct import unpack_from

FORMATS={"image/png": ("png", b"\x89PNG\r\n\x1a\n"), "image/jpeg": ("jpg", b"\xff\xd8\xff")}
SAFE=re.compile(r"^[A-Za-z0-9_.-]+\.(?:png|jpg)$")


def images(glb):
    raw=glb.read_bytes()
    if len(raw)<20 or unpack_from("<4sII",raw)!=(b"glTF",2,len(raw)):
        raise ValueError(f"Invalid glTF binary header: {glb}")
    i,chunks=12,{}
    while i+8<=len(raw):
        n,tag=unpack_from("<I4s",raw,i)
        i+=8
        if i+n>len(raw) or tag in chunks:
            raise ValueError(f"Invalid glTF chunks: {glb}")
        chunks[tag]=raw[i:i+n]
        i+=n
    if i!=len(raw) or b"JSON" not in chunks:
        raise ValueError(f"Incomplete glTF chunks: {glb}")
    parsed=json.loads(chunks[b"JSON"])
    for img in parsed.get("images",[]):
        fmt=FORMATS.get(img.get("mimeType"))
        if fmt is None or "bufferView" not in img or not img.get("name"):
            continue
        extension,magic=fmt
        key=f"{glb.stem}_{img['name']}.{extension}"
        if not SAFE.fullmatch(key):
            continue
        box=parsed["bufferViews"][img["bufferView"]]
        if box["buffer"]!=0 or parsed["buffers"][0].get("uri"):
            continue
        start,end=box.get("byteOffset",0),box.get("byteOffset",0)+box["byteLength"]
        buf=chunks.get(b"BIN\0",b"")
        if not 0<=start<end<=len(buf) or not buf[start:end].startswith(magic):
            raise ValueError(f"Unsafe texture view: {glb} {key}")
        yield key,buf[start:end]


def candidates(root, targets):
    seen=set()
    for target in sorted(targets):
        p=PurePosixPath(target)
        if p.parts[:2]!=("art","bd04") or ".." in p.parts or not SAFE.fullmatch(p.name) or target!=p.as_posix():
            raise ValueError(f"Outside Breakwater derived-asset scope: {target}")
        if target in seen:
            raise ValueError(f"Repeated target: {target}")
        seen.add(target)
        parent=(root/Path(p.parent)).resolve()
        if not parent.is_relative_to(root):
            raise ValueError(f"Source outside repository: {target}")
        choices=[(s,b) for s in sorted(parent.glob("*.glb")) if s.resolve().is_relative_to(root)
                 for n,b in images(s) if p.name==n]
        if len(choices)!=1:
            raise ValueError(f"Expected one embedded texture source, found {len(choices)}: {target}")
        yield target,*choices[0]


def main():
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("requests",type=Path,help="One exact relative path per line")
    cli.add_argument("--root",type=Path,default=Path("."))
    cli.add_argument("--output",type=Path,help="Optional disposable cache root (not tracked art)")
    args=cli.parse_args()
    root=args.root.resolve()
    matches=list(candidates(root,[p.strip() for p in args.requests.read_text().splitlines() if p.strip()]))
    if not matches:
        raise ValueError("No cache requests")
    if args.output:
        cache=args.output.resolve()
        if cache==root or cache.is_relative_to(root):
            raise ValueError("Use a separate disposable cache outside the source checkout")
        for path,_,doc in matches:
            dest=(cache/Path(path)).resolve()
            if not dest.is_relative_to(cache) or (dest.exists() and dest.read_bytes()!=doc):
                raise ValueError(f"Refusing to replace unrelated cache data: {path}")
        for path,_,doc in matches:
            dest=cache/Path(path)
            dest.parent.mkdir(parents=True,exist_ok=True)
            if not dest.exists():
                with dest.open("xb") as f:
                    f.write(doc)
    report=[dict(derived_texture=p,source_glb=s.relative_to(root).as_posix(),
                 bytes=len(b),sha256=hashlib.sha256(b).hexdigest()) for p,s,b in matches]
    print(json.dumps(report,indent=2))


if __name__=="__main__":
    main()
