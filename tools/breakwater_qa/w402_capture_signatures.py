"""Losslessly checkpoint W402's native witness dictionaries and replay exact comparisons."""
import argparse
import base64
import hashlib
import json
import shutil
import subprocess
import zlib
from pathlib import Path

ENGINE = "4.8.stable.official.6b1d9928d"
ENTRY = "examples/breakwater_r74/west_walk/WestFootwayQA.tscn"
PATHS = ("art", "assets", "data", "docs/breakwater-docks/R7.1",
         "docs/breakwater-docks/qa/n04-va-y04-s81-owner-cells.json", "examples", "main.tscn", "models", "modules", "project.godot", "scripts")


def digest(raw):
    return hashlib.sha256(raw).hexdigest()


def fingerprint(commit):
    # Conservative: all tracked runtime roots, including assets and dynamically loaded source.
    graph = subprocess.check_output(["git","ls-tree",commit,"--",*PATHS]).decode()
    scene_blob = subprocess.check_output(["git","rev-parse",f"{commit}:{ENTRY}"],text=True).strip()
    path = shutil.which("godot")
    engine = subprocess.check_output([path,"--version"],text=True).strip()
    if engine != ENGINE:
        raise SystemExit(f"Unexpected engine: {engine}")
    return dict(scene=ENTRY, scene_blob=scene_blob, engine=engine,
                engine_binary_sha256=digest(Path(path).read_bytes()),
                runtime_roots_sha256=digest(graph.encode()), runtime_tree_entries=graph.splitlines())


def validation(raw):
    records=json.loads(raw)
    assert len(records)==1333 and all(records.values())
    assert sum(k.startswith("floor:") for k in records)==1305
    assert sum(k.startswith("panel:") for k in records)==28
    return records


def freeze(path,commit):
    raw=path.read_bytes()
    records=validation(raw)
    return dict(format="w402-native-witness-v1+b85-zlib", commit=commit, fingerprint=fingerprint(commit),
                native_bytes=len(raw), native_sha256=digest(raw), exact_records=len(records),
                encoded=base64.b85encode(zlib.compress(raw,9)).decode())


def compare(saved,path,commit):
    expected=fingerprint(commit)
    if saved["fingerprint"]!=expected:
        raise SystemExit("Runtime source or engine changed; remount original")
    raw=zlib.decompress(base64.b85decode(saved["encoded"]))
    assert len(raw)==saved["native_bytes"] and digest(raw)==saved["native_sha256"]
    original=validation(raw)
    candidate=validation(path.read_bytes())
    assert original.keys()==candidate.keys()
    changes=[]; ordinal=0
    for k,a in original.items():
        b=candidate[k]
        if a==b:
            continue
        if {x:y for x,y in a.items() if x!="face"}=={x:y for x,y in b.items() if x!="face"}:
            ordinal+=1
            continue
        changes.append(dict(probe=k,original=a,candidate=b))
    return dict(original=len(original),candidate=len(candidate),ordinal_only=ordinal,
                changed_semantic=len(changes),changed_panel_semantic=sum(c["probe"].startswith("panel:") for c in changes),
                changes=changes)


if __name__=="__main__":
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("operation",choices=["freeze","compare"])
    cli.add_argument("native",type=Path)
    cli.add_argument("commit")
    cli.add_argument("--baseline",type=Path)
    args=cli.parse_args()
    if args.operation=="freeze":
        result=freeze(args.native,args.commit)
    else:
        if args.baseline is None:
            cli.error("compare requires --baseline")
        result=compare(json.loads(args.baseline.read_text()),args.native,args.commit)
    print(json.dumps(result,indent=2))
    raise SystemExit(int(result.get("changed_semantic",0)>0))
