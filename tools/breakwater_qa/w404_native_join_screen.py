"""Reduce the unmodified W404 native capture to literal joint ownership inputs."""
from hashlib import sha256
import json
from pathlib import Path
import sys

from next_road_spans import polygon
from w404_miter_priority import insert

QA = Path("docs/breakwater-docks/qa")
ARMS = {
    "W404EastArmFootway": (0, -436.75, -1.0),
    "W404WestArmFootway": (2, 96.0, -1.0),
}


def screen(capture):
    data = Path(capture).read_bytes()
    doc = json.loads(data)
    ref = json.loads((QA/"west-footway-native-footprints.json").read_text())
    zone = insert(1.50)
    assert len(doc["old_cap_ids"]) == len(set(doc["old_cap_ids"])) == 94
    assert len(doc["macro"]["faces_world_xyz"]) and not doc["overlapping_old_native_road_cuts"]
    result = {}
    for name, (axis, terminal, sign) in ARMS.items():
        caps = [doc["cap_rows"][name+suffix] for suffix in ("StartHold", "EndHold")]
        assert [q["footprint_xz"] for q in caps] == ref["walk"][name]["caps"]
        old_cuts = doc["cuts"][name]
        emitted_xz = [[(x, z) for x, _, z in cut] for cut in old_cuts]
        assert [[list(p) for p in cut] for cut in emitted_xz] == ref["walk"][name]["cut"]
        # Select physical endpoint faces on both sides of the hard edge.
        def along(p):
            return sign*(p[axis]-terminal)
        old_strip = [q for q in old_cuts if max(map(along,q))>0 and min(map(along,q))>=0]
        assert not any(min(map(along,q)) < 0 < max(map(along,q)) for q in old_cuts)
        parts = {}
        rings = set()
        for key, row in doc["parts"].items():
            if not key.startswith(name):
                continue
            terminal_faces = [q for q in row["faces_world_xyz"]
                              if min(map(along,q[1:]))<=0<=max(map(along,q[1:]))]
            replacement = [q for q in row["faces_world_xyz"]
                           if min(map(along,q[1:]))>=0 and max(map(along,q[1:]))>0]
            rings.update(tuple(p) for q in terminal_faces for p in q[1:] if along(p)==0)
            parts[key.removeprefix(name)] = dict(face_count=row["face_count"],
                                                exact_terminal_faces_world_xyz=terminal_faces,
                                                exact_fade_faces_world_xyz=replacement)
        assert len(rings)==11 and len(parts)==5 and len(old_strip)==4
        removed = [polygon([(x,z) for x,_,z in q]) for q in old_strip]
        area = sum(p.Intersection(zone).GetArea() for p in removed)
        assert abs(area-3.0)<1e-8
        distances = [polygon(q["footprint_xz"]).Distance(zone) for q in caps]
        nearest = min(distances)
        assert abs(nearest-.130004882812)<1.e-8
        result[name] = dict(retained_terminal_ring_world_xyz=sorted(rings),
                            source_fade_cuts_world_xyz=old_strip, parts=parts,
                            all_old_cuts_verified=len(old_cuts), replaceable_overlap_m2=area,
                            cap_clearances_m=distances, caps=caps)
    return dict(scope="native original source only; no candidate or credit",
                source_sha256=sha256(data).hexdigest(), cap_ids=doc["old_cap_ids"],
                local_macro_faces=doc["macro"], original_arms=result,
                nominated_formation_m2=zone.GetArea(), existing_native_road_cuts_in_box=0)


if __name__ == "__main__":
    print(json.dumps(screen(sys.argv[1]), separators=(",",":")))
