"""Track every planned asset type without turning a preview into gameplay approval."""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path

REGISTER = "docs/breakwater-docks/R7.1/Breakwater_Docks_R7_Asset_Register.json"
NOTES = "docs/breakwater-docks/qa/asset-plan-evidence.json"
OUTPUT = "docs/breakwater-docks/qa/asset-plan-coverage.json"

LANES = {
    "Terrain, geology and drainage": "terrain/drainage engineering",
    "Roads and markings": "street design and road engineering",
    "Parking and arrivals": "gate/admin",
    "Building architecture": "architecture and entrances",
    "Occupied offices and welfare": "office/interior fit-out",
    "Warehouse and freight": "freight handling and yards",
    "Engineering and waste": "workshops / utilities / servicing",
    "Rail and heritage": "rail / dock heritage",
    "Waterfront and freighter": "waterfront and berth",
    "Skate geometry and integrated architecture": "skate design and rider tests",
    "Lighting and living detail": "lighting and lived-in surface details",
}
ALLOWED = {
    "native_preview": "At least one type-matched instance passed its documented native preview checks.",
    "visual_only_preview": "Type-matched mesh only; no traffic, occupancy, operating machinery or deck access.",
    "candidate_not_placed": "A candidate is recorded but not installed by this evidence.",
    "held": "This proposed use is held for access, grade, safety or other specified design evidence.",
}


def compile_coverage(root: Path, register: dict, ledger: dict) -> dict:
    planned = register["assets"]
    keys = {r["id"] for r in planned}
    if len(keys) != len(planned) or register["asset_type_count"] != len(planned):
        raise ValueError("Invalid or duplicate planned rows")
    by_id = defaultdict(list)
    seen = set()
    for row in ledger["entries"]:
        ident, anchor, state = (row[k] for k in ("id","anchor","state"))
        if ident not in keys or (ident,anchor) in seen or state not in ALLOWED:
            raise ValueError(f"Unknown type/status, or duplicate anchor for type: {row}")
        seen.add((ident,anchor))
        for source in row["repository_evidence"]:
            path = Path(source)
            if path.is_absolute() or ".." in path.parts or not (root/path).is_file():
                raise ValueError(f"Invalid evidence path: {source}")
        if not row["repository_evidence"] or not row["note"].strip() or not anchor.strip():
            raise ValueError(f"Missing auditable location and evidence: {row}")
        by_id[ident].append(row)
    rows, family = [], defaultdict(Counter)
    for row in planned:
        ident = row["id"]
        group = row["family"]
        witnesses = by_id[ident]
        states = {x["state"] for x in witnesses}
        coverage = next((x for x in ALLOWED if x in states),"not_yet_mapped")
        family[group]["total"] += 1
        family[group][coverage] += 1
        rows.append(dict(id=ident,family=group,asset_type=row["asset_type"],
                         lead_area=LANES[group],coverage=coverage,evidence=witnesses))
    return dict(register=REGISTER,planned_count=len(rows),evidence_count=len(seen),
                scope="Evidence mapping, not a placed-instance count or a claim that unmapped work is absent.",
                coverage_counts=dict(Counter(row["coverage"] for row in rows)),
                by_family={k:dict(v) for k,v in family.items()},rows=rows)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    root=Path(".")
    v=compile_coverage(root,json.loads((root/REGISTER).read_text()),json.loads((root/NOTES).read_text()))
    answer=json.dumps(v,ensure_ascii=False,separators=(",",":"))+"\n"
    if a.verify:
        if (root/OUTPUT).read_text()!=answer:
            raise SystemExit("Asset plan coverage evidence changed")
    else:
        print(answer,end="")


if __name__=="__main__":
    main()
