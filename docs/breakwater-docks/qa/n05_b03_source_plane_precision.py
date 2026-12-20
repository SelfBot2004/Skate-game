"""Generate same-footprint B03 cutters with alternative source-plane height rounding."""
import json
import math
import struct
import sys

from n05_b03_apron_support_audit import f32
from n05_b03_single_face import lift


def directed(y, direction):
    value = f32(y)
    if direction == "nearest" or value == y:
        return value
    if (direction == "down" and value > y) or (direction == "up" and value < y):
        # The B03 local heights are positive, so increasing IEEE bits increases Y.
        assert math.isfinite(value) and value > 0
        bits, = struct.unpack("<I", struct.pack("<f", value))
        return struct.unpack("<f", struct.pack("<I", bits + (1 if direction == "up" else -1)))[0]
    return value


def variants(cut):
    for axis in ("emitted", "rounded"):
        for direction in ("nearest", "down", "up"):
            for permutation in (0,1,2):
                changes=[]
                max_y_delta=0.
                affected=0
                for row in cut["changes"]:
                    original=[[f32(v) for v in p] for p in row["vertices"]]
                    exact={(p[0],p[2]):p[1] for p in original}
                    facets=[]
                    for triangle in row["new_faces"]:
                        new=[]
                        for x,y,z in triangle:
                            x32,z32=f32(x),f32(z)
                            sy=y if axis=="emitted" else lift(original,x32,z32)[1]
                            ry=exact.get((x32,z32),directed(sy,direction))
                            max_y_delta=max(max_y_delta,abs(ry-f32(y)))
                            affected+=ry!=f32(y)
                            new.append([x32,ry,z32])
                        facets.append(new[permutation:]+new[:permutation])
                    changes.append({"face_index":row["face_index"],"new_faces":facets})
                yield dict(mode=[axis,direction,permutation],affected_vertex_entries=affected,
                           max_y_delta_m=max_y_delta,changes=changes)

    for indices in [(row["face_index"],) for row in cut["changes"]] + [(4411,4418),(4416,4418)]:
        for permutation in (1,2):
            rounds=[]
            for row in cut["changes"]:
                offset=permutation if row["face_index"] in indices else 0
                rounds.append({"face_index":row["face_index"],
                    "new_faces":[t[offset:]+t[:offset] for t in row["new_faces"]]})
            yield dict(mode=["cyclic-source-subset",list(indices),permutation],
                       affected_vertex_entries=0,max_y_delta_m=0,changes=rounds)

    for selection in ("endpoint-incident","endpoint-near"):
        rounds=[]
        for row in cut["changes"]:
            facets=[]
            for t in row["new_faces"]:
                mode=0
                if row["face_index"]==4418:
                    distance=min(math.hypot(p[0]+195.,p[2]+40.) for p in t)
                    if distance==0 or (selection=="endpoint-near" and distance<.25):
                        mode=2
                facets.append(t[mode:]+t[:mode])
            rounds.append({"face_index":row["face_index"],"new_faces":facets})
        yield dict(mode=[selection,[4418],2],affected_vertex_entries=0,max_y_delta_m=0,changes=rounds)


if __name__=="__main__":
    with open(sys.argv[1],encoding="utf-8") as f:
        print(json.dumps(list(variants(json.load(f))),separators=(",",":")))
