"""Measure Pack06 marine facade fixtures against the held staff corridors."""
import argparse
import json
from pathlib import Path

from n08_gap_screen import ADVISORY, get, polygon, site


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("log",type=Path)
    args=p.parse_args()
    prefix="MARINE_UTILITY_FACADE_GATE "
    rows=[json.loads(s[len(prefix):]) for s in args.log.read_text().splitlines() if s.startswith(prefix)]
    if len(rows)!=1 or rows[0]["errors"]:
        raise ValueError(f"Native gate failed: {rows[0]['errors'] if rows else 'missing'}")
    native=rows[0]
    p=get("Breakwater_Docks_Masterplan_R7_1.json")
    arch={x["id"]:x for x in p["items"] if x["id"] in {"B11","B12"}}
    keep={}
    for x in p["items"]:
        if x["layer"] in ADVISORY or x["layer"] in {"lighting","props","signage"} or x["id"] in {"B11","B12","Y06"}:
            continue
        g=site(x)
        if g and not g.IsEmpty():keep[x["id"]]=g if g.IsValid() else g.MakeValid()
    result={}
    placed={}
    for name,row in native["bounds"].items():
        a,b=row["lower_xyz"],row["upper_xyz"]
        x0,z0,x1,z1=arch[row["host"]]["bounds"]
        if not (x0+.25<a[0]<b[0]<x1-.25) or a[1]<2.3:
            raise ValueError(f"Fixture outside its useful wall / head-clearance envelope: {name}")
        g=polygon([(a[0],a[2]),(b[0],a[2]),(b[0],b[2]),(a[0],b[2])])
        for prior,q in placed.items():
            if g.Intersects(q):raise ValueError(f"Fixture overlaps {prior}: {name}")
        placed[name]=g
        allow_above="ACC-"+row["host"] if name.endswith("StaffDoorSecurity") else None
        d,k=min((g.Distance(q),k) for k,q in keep.items() if k!=allow_above)
        if d<.4:
            raise ValueError(f"Reserve clearance failed {name}: {k} at {d} m")
        result[name]={"nearest_unrelated_reserve":k,"clearance_m":round(d,5),
                      "underside_y_m":round(a[1],5),"intentional_overhead_host_access":allow_above}
    print(json.dumps({"native":native,"audited_reserves":len(keep),"native_clearances":result,
        "limit":"Two fixtures above their own held staff door are deliberately overhead and have no collision. No operating lights or public access."},indent=2))


if __name__ == "__main__":
    main()
