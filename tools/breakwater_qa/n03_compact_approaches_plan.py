"""Conservative footprint and actual generator-cut checks for the N03 pilots."""
import argparse
import json
from pathlib import Path
from e03_west_footprint import union
from j17_preflight import authored_at
from n08_gap_screen import shift, station_grid, strip
from next_road_spans import footprint_checks, get
from road_followup_audit import reserve_geometry

MANIFEST=Path("examples/breakwater_r74/n03_compact_batch/spans.json")
PROGRESS=Path("docs/breakwater-docks/qa/road-completion-progress.json")
def build(native):
    common,own,land=reserve_geometry()
    guards=common|own["N03"]
    guards.pop("N03")
    named=[(k,g,g.GetEnvelope()) for k,g in guards.items()]
    profile=next(r["stations_m_x_z_y"] for r in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"] if r["id"]=="N03")
    road=next(r for r in get("R7_2_Traffic_and_Detail_Register.json")["roads"] if r["road"]=="N03")
    gaps=next(r["unbuilt_intervals_s_m"] for r in json.loads(PROGRESS.read_text())["remaining_by_road"] if r["road"]=="N03")
    assert road["width_m"]==7.3
    out=[]
    for row in json.loads(MANIFEST.read_text())["spans"]:
        a,b=row["start_m"],row["end_m"]
        lo,hi=a-1.25,b+1.25
        assert any(i<=lo-1.25 and hi+1.25<=j for i,j in gaps),row
        assert not any(lo<r["to_m"] and hi>r["from_m"] for r in road["sections"] if r["type"]=="hold"),row
        axis=lambda s:shift(lambda at:authored_at(profile,at)[0],s,-row["lateral_m"])
        # 10 mm conservative extra edge outside 7.30 m plus .54m compact treatment.
        envelope=strip(axis,station_grid(lo,hi,.075),-4.20,4.20)
        near=footprint_checks(envelope,named,8.)
        assert land.Contains(envelope) and near and near[0][0]>=.4,(row,near)
        actual=None
        if native:
            g=union(native[row["id"]])
            assert g.GetGeometryName()=="POLYGON" and g.IsValid() and land.Contains(g),row
            dd=footprint_checks(g,named,8.)
            assert dd and dd[0][0]>=.4,(row,dd)
            actual=dict(cut_area_m2=round(g.GetArea(),6),nearest=[dict(id=i,clearance_m=round(d,6)) for d,i in dd[:6]])
        out.append(dict(id=row["id"],hard_s_m=[a,b],length_m=b-a,lateral_m=row["lateral_m"],formation_s_m=[lo,hi],
                        conservative_nearest=[dict(id=i,clearance_m=round(d,6)) for d,i in near[:6]],exact_cut=actual))
    return dict(status="EXACT_GENERATOR_CUT_SCREEN" if native else "PLAN_SCREEN_ONLY",scope="capped N03 pilots only",
                reserves=len(named),asphalt_width_m=7.3,native_candidate_m=sum(r["length_m"] for r in out),rows=out)
if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--godot-log",type=Path)
    a=p.parse_args()
    exact=None
    if a.godot_log:
        raw=next(s.removeprefix("N03_COMPACT_CUTS ") for s in a.godot_log.read_text().splitlines() if s.startswith("N03_COMPACT_CUTS "))
        m=json.loads(raw)
        assert not m["rejected"],m["rejected"]
        exact=m["cuts"]
    print(json.dumps(build(exact),indent=2))
