"""Screen actual native Y44 silhouettes and colliders against other plan reserves."""
import argparse
import json
from pathlib import Path
from n08_gap_screen import ADVISORY, get, polygon, site


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("log", type=Path)
    a = p.parse_args()
    prefix = "MARINE_REPAIR_TERRACE_GATE "
    rows = [json.loads(s[len(prefix):]) for s in a.log.read_text().splitlines() if s.startswith(prefix)]
    if len(rows) != 1 or rows[0]["errors"]:
        raise ValueError(f"Native gate failed or did not run: {rows}")
    row = rows[0]
    plan = get("Breakwater_Docks_Masterplan_R7_1.json")
    bounds = next(q["bounds"] for q in plan["items"] if q["id"] == "Y44")
    reserves = {}
    for obj in plan["items"]:
        if obj["id"] == "Y44" or obj["layer"] in ADVISORY:
            continue
        geom = site(obj)
        if geom and not geom.IsEmpty():
            reserves[obj["id"]] = geom if geom.IsValid() else geom.MakeValid()
    outcomes = {}
    for name, (lo, hi) in row["native_bounds"].items():
        if not (bounds[0] < lo[0] < hi[0] < bounds[2] and bounds[1] < lo[2] < hi[2] < bounds[3]):
            raise ValueError(f"Not inside Y44 service terrace: {name}")
        g = polygon([(lo[0], lo[2]), (hi[0], lo[2]), (hi[0], hi[2]), (lo[0], hi[2])])
        d, k = min((g.Distance(r), key) for key, r in reserves.items())
        if d < 3.0:
            raise ValueError(f"Shore/road/yard clearance too small: {name} to {k} ({d:.6f} m)")
        outcomes[name] = {"nearest_protected_reserve": k, "clearance_m": round(d, 6)}
    print(json.dumps({"host": "Y44", "native": row, "audited_reserves": len(reserves),
        "actual_bounds_reserve_pairs": len(reserves) * len(outcomes), "clearances": outcomes,
        "limit": "Native static fit only; no opening, traversable vessel, change to H03D or operating hardware."}, indent=2))


if __name__ == "__main__":
    main()
