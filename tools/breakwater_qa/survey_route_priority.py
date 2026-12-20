#!/usr/bin/env python3
"""Prioritize planned Breakwater junctions without inferring playable access."""
import json
from pathlib import Path


def indexed(rows, key):
    out = {r[key]: r for r in rows}
    if len(out) != len(rows):
        raise ValueError("Duplicate survey or evidence ID")
    return out


def summarize(register, ledger):
    road_ids = set(indexed(register["roads"], "road"))
    if road_ids != set(indexed(ledger["roads"]["by_road"], "road")):
        raise ValueError("Road ledger differs from survey")
    plan = indexed(register["junctions"], "id")
    gates = indexed(ledger["junctions"]["by_site"], "id")
    crossings = indexed(ledger["crossings"]["by_site"], "id")
    reserved = indexed(register["physical_crossing_candidates"], "id")
    if plan.keys() != gates.keys() or crossings.keys() != reserved.keys():
        raise ValueError("Missing junction or crossing gate")
    if any(g["ordinary_access"] != "held" for g in (*gates.values(), *crossings.values())):
        raise ValueError("This planning screen only supports held sites")
    for k, c in crossings.items():
        r = reserved[k]
        if (c["road"], c["station_m"], sorted(c["routes"])) != (r["road"], r["chainage_m"], sorted(r["routes"])):
            raise ValueError(f"Crossing survey mismatch: {k}")
    edges = {}
    for k, r in plan.items():
        roads = set(r["roads"])
        if len(roads) != len(r["roads"]) or not roads <= road_ids or roads != set(gates[k]["roads"]):
            raise ValueError(f"Junction survey mismatch: {k}")
        edges[k] = roads

    def groups(omit=None):
        adjacency = {r: set() for r in road_ids}
        for k, linked in edges.items():
            if k != omit:
                for r in linked:
                    adjacency[r].update(linked)
        unseen = set(road_ids)
        result = []
        while unseen:
            stack = [min(unseen)]
            group = set()
            while stack:
                m = stack.pop()
                if m in unseen:
                    unseen.remove(m)
                    group.add(m)
                    stack.extend(adjacency[m] & unseen)
            result.append(sorted(group))
        return sorted(result)

    def pairs(components):
        return sum(len(g) * (len(g) - 1) // 2 for g in components)

    network = groups()
    rows = [dict(id=k, planned_road_pairs_disconnected_if_omitted=pairs(network)-pairs(groups(k)),
                 closed_preview_evidence=gates[k]["closed_preview"] is not None,
                 ordinary_access="held") for k in plan]
    rows.sort(key=lambda r: (-r["planned_road_pairs_disconnected_if_omitted"], r["id"]))
    return dict(scope="Planned road connectivity only; not built or playable connections.",
                planned_components=network, crossing_reservations=len(crossings), ordinary_open_sites=0,
                review_priority=rows)


if __name__ == "__main__":
    base = Path("docs/breakwater-docks")
    def read(path):
        return json.loads((base / path).read_text())
    print(json.dumps(summarize(read("R7.1/R7_2_Traffic_and_Detail_Register.json"),
                               read("qa/road-path-workflow-status.json")), indent=2))
