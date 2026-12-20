"""Exact comparison of unchanged and disposable release probes."""
import argparse,hashlib,json
from pathlib import Path
P=argparse.ArgumentParser(description=__doc__)
P.add_argument("log_directory",type=Path)
root=P.parse_args().log_directory
def marker(filename,start):
    lines=[x.split(" ",1)[1] for x in (root/filename).read_text().splitlines() if x.startswith(start+" ")]
    assert len(lines)==1
    return json.loads(lines[0]),hashlib.sha256(lines[0].encode()).hexdigest()

native,_=marker("e03-normal-load-shallow.log","E03_REAL_NORMAL_LOAD")
stock,stock_hash=marker("e03-normal-load-stock-release.log","E03_STOCK_RELEASE_CONTROLS")
assert len(stock["results"])==12
assert stock_hash=="eb7d7b4f88bc9725175b117946356e9a84845f36a552ff12caa02c459fbd0f85"
def changes(path):
    candidate,h=marker(path,"E03_STOCK_RELEASE_CONTROLS")
    assert not candidate["issues"] and len(candidate["results"])==12
    return {"hash":h,"exact_match_with_stock":h==stock_hash,
            "changed_cases":[{"profile":a["profile"],"direction":a["dir"],"differences":{
                k:[p,b[k]] for k,p in a.items() if p!=b[k]}}
                for a,b in zip(stock["results"],candidate["results"]) if a!=b]}
report={"scope":"Actual Central source asphalt only. No route, cap or full host mount.",
        "engine_caveat":"Pinned Godot floor snap uses MAX(floor_snap_length, safe_margin). Any no-fallback claim comes from collider-matched reported slide contacts, not zero setting alone.",
        "native":native,"release_stock_hash":stock_hash,
        "unbounded":changes("e03-normal-load-release2.log"),
        "shallow":changes("e03-normal-load-shallow-release.log")}
print(json.dumps(report,indent=2,sort_keys=True))
