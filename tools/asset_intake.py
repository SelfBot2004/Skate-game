"""Fail-closed metadata and payload checks for explicitly staged new assets."""
import argparse
import hashlib
import json
import math
import re
from pathlib import Path
from urllib.parse import urlsplit

LICENSES = {"CC0-1.0", "CC-BY-4.0", "MIT", "Apache-2.0"}
FIELDS = {"file", "source", "author", "license", "sha256", "dimensions_m",
          "lods", "collision", "notes"}

def require(ok, reason):
    if not ok:
        raise ValueError(reason)

def meaningful(value):
    return isinstance(value, str) and bool(value.strip())

def payload(root, entry):
    name = entry.get("file")
    require(meaningful(name) and not Path(name).is_absolute()
            and "\\" not in name and ".." not in Path(name).parts, "invalid file path")
    file = (root / name).resolve()
    require(file.is_relative_to(root) and file.is_file(), "missing or escaped file")
    digest = entry.get("sha256")
    require(isinstance(digest, str) and re.fullmatch(r"[0-9a-f]{64}", digest), "invalid SHA-256")
    with file.open("rb") as stream:
        got = hashlib.file_digest(stream, "sha256").hexdigest()
    require(got == digest, "payload SHA-256 mismatch")
    return file

def validate(entry, root):
    require(isinstance(entry, dict) and set(entry) == FIELDS, "unexpected or missing metadata fields")
    require(meaningful(entry["source"]), "missing source")
    url = urlsplit(entry["source"])
    require(url.scheme == "https" and bool(url.hostname) and not url.username and not url.password,
            "expected an HTTPS provenance URL without credentials")
    require(meaningful(entry["author"]), "missing author")
    require(isinstance(entry["license"], str) and entry["license"] in LICENSES,
            "license not supported for public intake; manual review required")
    size = entry["dimensions_m"]
    require(isinstance(size, list) and len(size) == 3 and all(
        type(v) in (int, float) and math.isfinite(v) and v >= 0 for v in size)
        and sum(v > 0 for v in size) >= 2, "invalid dimensions")
    require(meaningful(entry["notes"]), "missing collision/attribution notes")
    names = {payload(root, entry)}
    lods = entry["lods"]
    require(isinstance(lods, list), "expected ordered LOD records")
    for i, lod in enumerate(lods, 1):
        require(isinstance(lod, dict) and set(lod) == {"level", "file", "sha256"}
                and type(lod["level"]) is int and lod["level"] == i, "expected contiguous LOD levels from 1")
        file = payload(root, lod)
        require(file not in names, "duplicate payload")
        names.add(file)
    require(isinstance(entry["collision"], list), "expected collision records (empty for decoration)")
    for item in entry["collision"]:
        require(isinstance(item, dict) and set(item) == {"kind", "file", "sha256"}, "invalid collision record")
        kind = item["kind"]
        require(kind in ("collision", "grind"), "unknown collision kind")
        file = payload(root, item)
        require(file not in names and file.stem.endswith("_Col" if kind == "collision" else "_Grind"),
                "duplicate payload or incorrect _Col/_Grind suffix")
        names.add(file)
    return names

def unique_object(items):
    entries = {}
    for key, value in items:
        require(key not in entries, f"duplicate JSON key: {key}")
        entries[key] = value
    return entries

def run(root, manifest):
    records = json.loads(manifest.read_text(encoding="utf-8"), object_pairs_hook=unique_object)
    require(isinstance(records, list) and records, "expected a nonempty asset array")
    seen = set()
    for i, row in enumerate(records, 1):
        try:
            files = validate(row, root)
            require(not files.intersection(seen), "payload already attributed in this manifest")
            seen.update(files)
        except (ValueError, OverflowError, OSError) as exc:
            raise ValueError(f"asset {i}: {exc}") from exc
    return len(records)

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("manifest", type=Path)
    p.add_argument("--root", type=Path, required=True, help="isolated intake directory")
    a = p.parse_args()
    try:
        print(f"Verified {run(a.root.resolve(), a.manifest)} staged asset record(s)")
    except (ValueError, OSError) as exc:
        p.exit(1, f"Asset intake refused: {exc}\n")

if __name__ == "__main__":
    main()
