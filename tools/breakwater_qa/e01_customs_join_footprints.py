"""Validate the exact small native E01 customs infill; no traffic opening."""
import argparse
import json
from pathlib import Path

from e03_west_footprint import union
from east_link_reservations import guards
from next_road_spans import footprint_checks, get, polygon, rect


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("native",type=Path)
    parser.add_argument("baseline",type=Path,help="exact prior cap/footway recompilation and physical comparison")
    a=parser.parse_args()
    native=json.loads(a.native.read_text())
    reference=json.loads(a.baseline.read_text())
    if set(reference["existing_footways"]) != {"K304WestFootway","K304MiddleFootway","K304EastFootway","B20ProtectedFootway"}:
        raise ValueError("Missing exact currently built pavement reservations")
    prior_panels=reference["retained_panels"]
    if len(prior_panels)!=2 or not all(x["exact_geometry_bytes"] for x in prior_panels):
        raise ValueError("Missing byte-for-byte old cap geometry proof")
    if sorted(x["footprint"] for x in prior_panels)!=sorted(native["outer_caps"]):
        raise ValueError("Integrated trial outer panels differ from the exact older panels")
    if native["hard_s_m"] != [140.25,146.25] or len(native["outer_caps"]) != 2 or not native["new_cut"]:
        raise ValueError("Missing exact native short infill or original outer limits")
    keep=guards("E01",get("R7_2_Traffic_and_Detail_Register.json"))
    for name,row in reference["existing_footways"].items():
        if not row["cut"] or len(row["caps"])!=2:
            raise ValueError(name+" missing exact older footprint")
        keep["existing-footway:"+name]=union(row["cut"]+row["caps"])
    # The whole future construction sleeve is a conservative land-take
    # screen for the NEW 6 m only. It is not an as-built footprint at the
    # pre-existing western cap. Show that unchanged inherited relationship
    # explicitly alongside real, as-built cap-to-path clearance.
    sleeves={name+"-unbuilt-future-sleeve":keep[name].Buffer(.25,16)
             for name in ("K3-04","W6-B20")}
    lamps=json.loads(
        Path("docs/breakwater-docks/qa/warehouse-wall-lights-native.json").read_text())
    for asset in lamps["native"]["assets"]:
        keep[f'installed-lamp:{asset["id"]}']=rect(asset["model_bounds"])
    evidence={}
    for name,key in [("gap_formation","new_cut"),("outer_panels","outer_caps")]:
        layout=union(native[key])
        if layout.IsEmpty() or not layout.IsValid(): raise ValueError(name+" is invalid")
        native_scope=keep | sleeves if name=="gap_formation" else keep
        pairs=footprint_checks(layout,[(k,v,v.GetEnvelope()) for k,v in native_scope.items()],16.)
        if not pairs: raise ValueError(name+" has no native clearance witness")
        gap,near=pairs[0]
        evidence[name]={"area_m2":round(layout.GetArea(),6),"closest":near,"min_clearance_m":round(gap,6),
                        "nearest_m":{k:round(d,6) for d,k in pairs[:10]},"pass":gap>=.40}
    old_shape=union(native["outer_caps"])
    sleeve_diag={k:round(old_shape.Distance(v),6) for k,v in sleeves.items()}
    actual_built={k:round(old_shape.Distance(v),6) for k,v in keep.items() if k.startswith("existing-footway:")}
    out={"retained_panels_exact":True,"old_panels_to_speculative_full_sleeves_m":sleeve_diag,
         "old_panels_to_actual_built_footways_m":actual_built,"status":"CLOSED_NATIVE_LINK_ONLY","new_hard_m":6.0,"joined_hard_m":54.75,
         "survey_s_m":native["hard_s_m"],"reserve_count":len(keep),"checks":evidence,
         "passes":all(x["pass"] for x in evidence.values())}
    print(json.dumps(out,indent=2))
    return int(not out["passes"])


if __name__=="__main__":
    raise SystemExit(main())
