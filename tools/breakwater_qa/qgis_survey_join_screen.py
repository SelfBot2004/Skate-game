#!/usr/bin/env python3
"""Inspect the held R7.4 connection sites using system PyQGIS, without edits."""
import json
import math
from pathlib import Path

from qgis.core import QgsGeometry, QgsPointXY

DATA = Path("docs/breakwater-docks/R7.1")


def read(name):
    return json.loads((DATA / name).read_text())


def geometry(points):
    return QgsGeometry.fromPolylineXY([QgsPointXY(*p) for p in points])


def screen(master, traffic):
    axes = {i["id"]: geometry(i["points"]) for i in master["items"]
            if i["kind"] == "line" and i["layer"] in {"roads", "paths", "skate_routes", "parking_access"}}
    rows = []
    for kind, records in (
        ("junction", traffic["junctions"]),
        ("crossing", traffic["physical_crossing_candidates"]),
    ):
        for r in records:
            site = QgsPointXY(*r["point_xz"])
            point = QgsGeometry.fromPointXY(site)
            refs = r["roads"] if kind == "junction" else [r["road"], *r["routes"]]
            legs = []
            for key in sorted(set(refs)):
                if key not in axes:
                    legs.append({"id": key, "reason": "no surveyed line axis; review manually"})
                    continue
                projection = axes[key].nearestPoint(point)
                if projection.isEmpty():
                    raise ValueError(f"Cannot project {r['id']} onto {key}")
                foot = projection.asPoint()
                distance = math.hypot(site.x() - foot.x(), site.y() - foot.y())
                legs.append(dict(id=key, projected_xz_m=[round(foot.x(), 6), round(foot.y(), 6)],
                                 centreline_offset_m=round(distance, 6)))
            rows.append(dict(id=r["id"], kind=kind, site_xz_m=r["point_xz"], legs=legs))
    return dict(scope="Read-only plane offsets to surveyed lines; no collision or release evidence. A crossing need not lie on a path centreline.",
                sites=rows)


if __name__ == "__main__":
    result = screen(read("Breakwater_Docks_Masterplan_R7_1.json"),
                    read("R7_2_Traffic_and_Detail_Register.json"))
    print(json.dumps(result, indent=2))
