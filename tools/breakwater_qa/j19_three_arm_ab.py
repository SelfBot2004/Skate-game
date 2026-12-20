#!/usr/bin/env python3
"""Compare the held J19 stock and separate shallow-force routes without a release gate."""
import argparse
import json
from pathlib import Path

MARKER="J19_THREE_ARM_STOCK "


def read(path):
    data=path.read_text().splitlines()
    if data and data[0].lstrip().startswith("{") and not any(l.startswith(MARKER) for l in data):
        return json.loads("\n".join(data))
    matches=[json.loads(l[len(MARKER):]) for l in data if l.startswith(MARKER)]
    if len(matches)!=1:
        raise ValueError("Expected exactly one completed native J19 summary")
    return matches[0]


def compare(stock,trial):
    def key(r):
        return (r["arm"],r["direction"],r["lateral_m"])

    def counts(r):
        return dict(crossed=r["crossed"],strict=r["strict_pass"],caps=r["original_cap_rays_passed"],
                    floor_flag_ticks=sum(len(x["floor_flags"]) for x in r["cases"]),
                    wheel_misses=sum(x["wheel_misses"] for x in r["cases"]),
                    support_misses=sum(x["missing_native_support"] for x in r["cases"]),
                    side_contacts=sum(x["wrong_side"] for x in r["cases"]))

    a,b=stock["cases"],trial["cases"]
    if len(a)!=18 or len(b)!=18 or [key(r) for r in a]!=[key(r) for r in b]:
        raise ValueError("Case order/content differs from baseline")
    if stock["scope"]!=trial["scope"] or stock["trials"]!=trial["trials"]:
        raise ValueError("Case scope mismatch")
    remaining=[]
    for before,after in zip(a,b):
        if not after["strict"]:
            remaining.append(dict(case=key(after),wrong_side=after["wrong_side"],
                                  floor_flags=after["floor_flags"],wheel_misses=after["wheel_misses"],
                                  original_floor_flags=len(before["floor_flags"])))
    return dict(scope="EXPERIMENTAL_AB_DIAGNOSTIC_NO_PRODUCTION_CHANGE_NO_OPENING",
                stock=counts(stock),trial=counts(trial),
                strict_recovered=sum(int(b["strict"] and not a["strict"]) for a,b in zip(a,b)),
                strict_regressions=sum(int(a["strict"] and not b["strict"]) for a,b in zip(a,b)),
                remaining=remaining)


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("stock",type=Path)
    p.add_argument("trial",type=Path)
    a=p.parse_args()
    print(json.dumps(compare(read(a.stock),read(a.trial)),indent=2))
