"""Select a candidate W402 outer panel plan; does not mount or retire any stop."""
import json

from w402_lower_extension_screen import CLEAR, add, context, footprint_checks, scale, strip


def screen():
    a, v, _, guards, land = context()
    old = guards.pop("W402LowerFootway")
    index = [(key, value, value.GetEnvelope()) for key, value in guards.items()]

    def at(s):
        return add(a, scale(s, v))

    records = []
    for station in (7.87, 7.97, 8.12, 8.22, 8.37):
        poly = strip(at(station-.09), at(station+.09), v, 1.51)
        nearest = footprint_checks(poly, index, 2.)
        records.append(dict(station_m=station, centre_xz=at(station),
                            guard_clearance_m={key: value for value,key in nearest},
                            original_lower_envelope_clearance_m=poly.Distance(old),
                            on_land=bool(land.Contains(poly)),
                            passes_plan=bool(nearest and nearest[0][0] >= CLEAR and land.Contains(poly))))
    return dict(scope="PLAN_ONLY_NO_OUTSIDE_STOP_OR_ROUTE", width_m=3.02, depth_m=.18,
                preferred_station_m=7.97, guards=len(index), alternatives=records)


if __name__ == "__main__":
    print(json.dumps(screen(), indent=2))
