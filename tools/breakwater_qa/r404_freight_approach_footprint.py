"""Audit R404 actual emitted full formation, asphalt and two closures."""
from pathlib import Path
import argparse
import json

from e03_west_footprint import union
from next_road_spans import footprint_checks, get, polygon
from west_footway_footprints import reserves

QA = Path("docs/breakwater-docks/qa")

def verify(data):
    shapes = reserves()
    # Only the surveyed route we are realizing is excluded. Cross-owned
    # crossings keep six-metre protection and junctions keep eight metres.
    shapes.pop("R404")
    for p in sorted(QA.glob("*exact.json")):
        prior = json.loads(p.read_text())
        for id_, entry in prior.get("walk", {}).items():
            shapes["ExactFootway:" + id_] = union(entry["cut"] + entry["caps"])
        for key in ("exact_prior_road_caps", "exact_prior_road_cuts"):
            if prior.get(key):
                shapes[f"ExactPrior:{p.stem}:{key}"] = union(prior[key])
    ledger = json.loads((QA/"road-link-pass-progress.json").read_text())
    before = next(x for x in ledger["remaining_by_road"] if x["road"] == "R404")
    s0, s1 = 22.5, 26.95
    got = [s0, s1] in [r["new_s_m"] for r in ledger["counted_rows"] if r["road"] == "R404"]
    assert got or any(a <= s0-1.25 and s1+1.25 <= b for a, b in before["unbuilt_intervals_s_m"])
    boundary = polygon(get("Breakwater_Docks_Masterplan_R7_1.json")["land_polygon"])
    assert len(data["physical_caps"]) == 2
    assert len(data["road_cut"]) >= 12
    polys = {"formation": union(data["road_cut"]), "hard_asphalt": union(data["asphalt"])}
    polys.update({"cap_" + str(i): polygon(cap) for i, cap in enumerate(data["physical_caps"],1)})
    assert 30.7 <= polys["hard_asphalt"].GetArea() <= 31.6, polys["hard_asphalt"].GetArea()
    assert polys["formation"].Contains(polys["hard_asphalt"])
    tested = {}
    for name, g in polys.items():
        assert g.IsValid() and not g.IsEmpty() and boundary.Contains(g)
        ds = footprint_checks(g, [(k, s, s.GetEnvelope()) for k, s in shapes.items()], 5.0)
        assert ds and ds[0][0] >= .40, (name, ds[:6])
        tested[name] = dict(area_m2=round(g.GetArea(),6),nearest_m={k:round(d,6) for d,k in ds[:8]})
    return dict(status="CLOSED_R404_FREIGHT_APPROACH",hard_s_m=[s0,s1],new_surveyed_hard_m=4.45,
                asphalt_survey_width_m=7.,translated_m=1.7,protected_footprints=len(shapes),
                protected_site_scope="P06, K7-02, PC52 and nearby native footway cuts/caps unchanged; no open route",
                exact=tested)

if __name__ == "__main__":
    a=argparse.ArgumentParser(description=__doc__)
    a.add_argument("native_export",type=Path)
    a.add_argument("--verify",action="store_true")
    opts=a.parse_args()
    result=json.dumps(verify(json.loads(opts.native_export.read_text())),indent=2)+"\n"
    if opts.verify and result != (QA/"r404-freight-approach-clearance.json").read_text():
        raise SystemExit("exact R404 audit differs")
    print(result,end="")
