"""Read-only K3-07 corner grade coupon. Fails installation if PC18 loses area."""
import json
import math
import sys

from east_link_reservations import guards
from e05_pc18_stagger_screen import audit
from next_road_spans import get, polygon


def gradient(a, b, c):
    dx, dz = b[0]-a[0], b[2]-a[2]
    ex, ez = c[0]-a[0], c[2]-a[2]
    dy, ey = b[1]-a[1], c[1]-a[1]
    det = dx*ez-dz*ex
    return ((dy*ez-dz*ey)/det, (dx*ey-dy*ex)/det)


def screen(raw):
    offsets = audit(raw)["offsets"]
    start_source = {row["u_m"]:row["start_y_m"] for row in raw["samples"][0]["rows"]}
    pairs = []
    for u in (-5.46,-5.235):
        row = offsets[str(u)]
        old = row["start_xz"]
        crossing = row["first_protected"]["K3-07"]
        end = crossing["probe_end_xz"]
        distance = crossing["distance_along_chord_m"]
        t = distance/math.dist(old,end)
        tie = [x+(y-x)*t for x,y in zip(old,end)]
        h = start_source[u]
        pairs.append(([old[0],h,old[1]], [tie[0],h-.04*distance,tie[1]]))
    points = [pairs[0][0],pairs[0][1],pairs[1][1],pairs[1][0]]
    tri = [[points[i] for i in inds] for inds in ((0,1,2),(0,2,3))]
    slopes = [math.hypot(*gradient(*t))*100 for t in tri]
    poly = polygon([(x,z) for x,_,z in points])
    reserved = guards("E05",get("R7_2_Traffic_and_Detail_Register.json"))
    touches = {k:poly.Intersection(reserved[k]).GetArea() for k in ("K3-07","PC18:1")}
    assert poly.IsValid() and max(slopes)<=raw["grade_limit_pct"]
    assert touches["K3-07"]<1e-8 and touches["PC18:1"]>1e-8
    return {"status":"REJECTED_PC18_FOOTPRINT_DO_NOT_MOUNT",
            "scope":"source-derived off-host road-side planar coupon only; neither preserves PC18 nor defines a path-side mesh",
            "vertex_xyz_m":points,"triangle_gradient_pct":slopes,
            "footprint_m2":poly.GetArea(),"overlap_m2":touches,
            "area_left_after_protecting_pc18_m2":poly.Difference(reserved["PC18:1"]).GetArea(),
            "missing":"approved PC18 branch release or exact matched held original support faces and boundary heights at both sides of the hold; native K3-07 approach, edge crossfall and one-owner joins are not established"}


if __name__ == "__main__":
    print(json.dumps(screen(json.load(sys.stdin)),indent=2,sort_keys=True))
