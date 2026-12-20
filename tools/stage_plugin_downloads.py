#!/usr/bin/env python3
"""Resolve official release assets and stage explicitly selected downloads.
No installation or execution of downloaded code. Python standard library only.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import urllib.request
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / "tools/plugin_setup_sources.json"

def request(url):
    if urlparse(url).scheme != "https":
        raise ValueError("HTTPS required")
    return urllib.request.urlopen(urllib.request.Request(url, headers={
        "User-Agent": "SkateLab-setup-staging",
        "Accept": "application/vnd.github+json" if urlparse(url).hostname == "api.github.com" else "*/*"
    }), timeout=60)

def get_json(url):
    with request(url) as response:
        return json.load(response)

def catalog():
    manifest = json.loads(MANIFEST.read_text())
    result = {}
    for entry in manifest["github_releases"]:
        repo = entry["repo"]
        try:
            releases = get_json("https://api.github.com/repos/" + repo + "/releases?per_page=10")
            result[repo] = [{"tag": r["tag_name"], "prerelease": r["prerelease"],
                "assets": [{"name": a["name"], "url": a["browser_download_url"],
                            "size": a["size"], "digest": a.get("digest")}
                           for a in r["assets"]]}
                for r in releases if not r["draft"]]
        except Exception as exc:
            result[repo] = {"error": str(exc)}
    return result

def stage(selection, cache):
    records = []
    for item in selection:
        repo, tag, name = (item[k] for k in ("repo", "tag", "name"))
        allowed = {x["repo"] for x in json.loads(MANIFEST.read_text())["github_releases"]}
        if repo not in allowed or not re.fullmatch(r"[A-Za-z0-9._+-]+", name) or name in (".", ".."):
            raise ValueError("Unapproved repository or unsafe filename")
        if not item.get("compatibility_reviewed") or not item.get("license_reviewed"):
            raise ValueError("Review compatibility and license before selecting " + name)
        from urllib.parse import quote
        release = get_json("https://api.github.com/repos/" + repo + "/releases/tags/" + quote(tag, safe=""))
        asset = next(a for a in release["assets"] if a["name"] == name)
        expected = item.get("sha256") or (asset.get("digest") or "").removeprefix("sha256:")
        if not re.fullmatch(r"[a-fA-F0-9]{64}", expected):
            raise ValueError("Trusted SHA256 required for " + name)
        folder = cache / repo.replace("/", "__") / hashlib.sha256(tag.encode()).hexdigest()[:16]
        folder.mkdir(parents=True, exist_ok=True)
        dest = folder / name
        def digest(path):
            h = hashlib.sha256()
            with path.open("rb") as f:
                for block in iter(lambda: f.read(1024*1024), b""):
                    h.update(block)
            return h.hexdigest()
        if not dest.exists() or digest(dest) != expected.lower():
            tmp = dest.with_suffix(dest.suffix + ".part")
            try:
                with request(asset["browser_download_url"]) as response, tmp.open("wb") as out:
                    total = 0
                    for block in iter(lambda: response.read(1024*1024), b""):
                        total += len(block)
                        if total > asset["size"]:
                            raise ValueError("Download exceeds declared size")
                        out.write(block)
                if tmp.stat().st_size != asset["size"] or digest(tmp) != expected.lower():
                    raise ValueError("Size or SHA256 mismatch")
                os.replace(tmp, dest)
            finally:
                tmp.unlink(missing_ok=True)
        records.append({"repo": repo, "tag": tag, "name": name, "sha256": expected.lower(),
                        "path": str(dest), "url": asset["browser_download_url"],
                        "license": item.get("license"), "status": "staged_not_installed"})
        (cache / "download-lock.json").write_text(json.dumps(records, indent=2))
    return records

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--catalog", action="store_true")
    p.add_argument("--selection", type=Path)
    p.add_argument("--cache", type=Path, default=Path.home()/".cache/skatelab/setup")
    a = p.parse_args()
    if a.catalog:
        print(json.dumps(catalog(), indent=2))
    elif a.selection:
        print(json.dumps(stage(json.loads(a.selection.read_text()), a.cache), indent=2))
    else:
        p.error("Use --catalog or --selection")
if __name__ == "__main__":
    main()
