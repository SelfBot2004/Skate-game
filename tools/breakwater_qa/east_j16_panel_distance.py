"""Read back exact native panels and test the straight-chord negative control."""
import argparse
import json
import math
from pathlib import Path

def verify(body):
    assert not body["failures"] and body["center_xz_m"] == [26, -29]
    assert body["controlled_roads"] == ["E01", "E02", "E04"]
    assert body["radius_m"] == 8 and len(body["panels"]) == 2
    assert body["bidirectional_barrier_rays"] == 108
    assert body["protected_columns"] == 797
    a,b=[row["center_xz_m"] for row in body["panels"]]
    p=body["center_xz_m"]
    d=[b[k]-a[k] for k in (0,1)]
    length=math.hypot(*d)
    f=max(0.,min(1.,sum((p[k]-a[k])*d[k] for k in (0,1))/length**2))
    nearest=[a[k]+f*d[k] for k in (0,1)]
    distance=math.dist(nearest,p)
    assert abs(length-body["panel_center_separation_m"])<.0001
    assert distance < body["radius_m"],"the panel-to-panel chord no longer intersects J16"
    return dict(status="JUNCTION_HOLD_NOT_A_ROUTABLE_CONNECTION",
                exact_native_panel_gap_m=round(length,6), straight_chord_min_distance_to_j16_center_m=round(distance,6),
                j16_radius_m=body["radius_m"], protected_disk_intrusion_depth_m=round(body["radius_m"]-distance,6),
                explanatory_scope="A straight test-link between existing closures intersects a planned hold; no physical or graph link is generated.")

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("native",type=Path)
    a=p.parse_args()
    print(json.dumps(verify(json.loads(a.native.read_text())),indent=2))
