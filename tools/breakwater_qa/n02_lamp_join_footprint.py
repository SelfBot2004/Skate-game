#!/usr/bin/env python3
"""Audit emitted cut polygons against every protected site; no access disposition."""
import json
import sys
from pathlib import Path
from e03_west_footprint import union
from next_road_spans import ADVISORY, line, point, polygon, site

def audit(raw, docs):
    read = lambda name: json.loads((docs / name).read_text())
    before, after = (union(raw[name]) for name in ("before", "after"))
    assert after.IsValid() and not after.IsEmpty()
    overlap = sum(polygon(p).GetArea() for p in raw["after"]) - after.GetArea()
    assert abs(overlap) < 1e-5, overlap
    # The expanded road must not reclaim more than the 5.5m previously unowned
    # station band in plan; replaced transverse crowns still get native probes.
    gained = after.Difference(before) if raw["before"] else after
    plan = read("Breakwater_Docks_Masterplan_R7_1.json")
    traffic = read("R7_2_Traffic_and_Detail_Register.json")
    overlay = read("R7_4_Integration_and_Stunt_Register.json")
    protected = {}
    for row in plan["items"]:
        if row["id"] != "N02" and row["layer"] not in ADVISORY:
            geom = site(row)
            if geom is not None and not geom.IsEmpty():
                protected[row["id"]] = geom if geom.IsValid() else geom.MakeValid()
    for row in overlay["ground_stunt_assembly_register"]:
        protected["stunt:"+row["id"]] = polygon(row["envelope_polygon_xz"])
        protected["stunt access:"+row["id"]] = line(row["access_link_xz"]).Buffer(.3)
    for row in traffic["physical_crossing_candidates"]:
        for i, ends in enumerate(row["ends"]):
            protected[f'{row["id"]}:{i+1}'] = line(ends).Buffer(6., 24)
    for row in traffic["junctions"]:
        protected[row["id"]] = point(row["point_xz"]).Buffer(8., 24)
    work = gained if raw["before"] else after
    gaps = sorted((work.Distance(value), key) for key, value in protected.items())
    if raw["before"]:
        assert 64 < gained.GetArea() < 67, gained.GetArea()
        assert gaps[0][0] >= .4, gaps[:12]
    lamp_gap = after.Distance(protected["L-N02-10"])
    assert lamp_gap >= .4, lamp_gap
    # Existing two original outer formations and no new branch.
    assert after.GetGeometryCount() == 2, after.GetGeometryCount()
    return dict(projected_formation_m2=after.GetArea(), native_cut_overlap_m2=overlap,
                gained_plan_m2=None if not raw["before"] else gained.GetArea(),
                nearest_changed_footprints=gaps[:12], lamp_reserve_gap_m=lamp_gap,
                checked_footprints=len(gaps), hold_changes=0)

if __name__ == "__main__":
    print(json.dumps(audit(json.loads(Path(sys.argv[1]).read_text()),Path(sys.argv[2])),indent=2))
