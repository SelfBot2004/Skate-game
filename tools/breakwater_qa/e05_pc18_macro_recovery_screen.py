"""Guard screening of the native macro-recovery endpoint sweep (not a build)."""
import json
import sys

from east_link_reservations import guards
from next_road_spans import get, polygon


def audit(native):
    reservations = guards("E05", get("R7_2_Traffic_and_Detail_Register.json"))
    for sample in native["samples"]:
        left, *_, right = sample["rows"]
        shape = polygon([left["start_xz"], left["end_xz"],
                         right["end_xz"], right["start_xz"]])
        assert shape and shape.IsValid()
        sample["hard_width_straight_screen_m2"] = round(shape.GetArea(), 8)
        sample["intersecting_reservations_m2"] = {}
        for name, reserved in sorted(reservations.items()):
            area = shape.Intersection(reserved).GetArea()
            if area > 1e-8:
                sample["intersecting_reservations_m2"][name] = round(area, 8)
        rows = {row["u_m"]:row for row in sample["rows"]}
        sample["k3_07_by_band_m2"] = {}
        for name, a, b in [("negative_walk",-5.46,-3.66),("asphalt",-3.5,3.5),
                           ("positive_walk",3.66,5.46)]:
            aa, bb = rows[a], rows[b]
            band = polygon([aa["start_xz"],aa["end_xz"],bb["end_xz"],bb["start_xz"]])
            assert band and band.IsValid()
            sample["k3_07_by_band_m2"][name] = round(
                band.Intersection(reservations["K3-07"]).GetArea(),8)
    native["source_guard_count"] = len(reservations)
    return native


if __name__ == "__main__":
    print(json.dumps(audit(json.load(sys.stdin)), indent=2, sort_keys=True))
