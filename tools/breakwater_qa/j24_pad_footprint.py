"""Check native J24 collision cut and closure polygons against 918 guards."""
import argparse
import json
from pathlib import Path
from e03_west_footprint import union
from j24_pad_export import guards
from next_road_spans import footprint_checks, polygon

def verify(witness):
    ref=polygon(witness["formation_xz"])
    cut=union(witness["actual_cut_triangles"])
    assert cut.IsValid() and abs(cut.GetArea()-ref.GetArea())<.005
    assert 66.<cut.GetArea()<70.
    # Native GDScript 32-bit vector conversion can yield tiny independent
    # roundoff near an edge. Bound total symmetric-difference area too.
    assert cut.SymDifference(ref).GetArea()<.012
    assert len(witness["physical_caps"])==3
    keep=guards()
    shapes={"macro_cut":cut, **{f"cap_{i+1}":polygon(a) for i,a in enumerate(witness["physical_caps"])}}
    results={}
    for id,g in shapes.items():
        nearest=footprint_checks(g,[(k,v,v.GetEnvelope()) for k,v in keep.items()],5.)
        assert g.IsValid() and nearest and nearest[0][0]>=.40, (id,nearest)
        results[id]={"area_m2":round(g.GetArea(),6),"nearest_m":{k:round(d,6) for d,k in nearest}}
    return dict(status="CLOSED_J24_NO_ROAD_CREDIT",road_ledger_add_m=0,
                checked_protected_geometry_count=len(keep),native=results)

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("witness",type=Path)
    p.add_argument("--verify",action="store_true")
    a=p.parse_args()
    out=json.dumps(verify(json.loads(a.witness.read_text())),indent=2)+"\n"
    if a.verify and out!=Path("docs/breakwater-docks/qa/j24-pad-clearance.json").read_text():
        raise SystemExit("Exact J24 footprint audit differs")
    print(out,end="")
