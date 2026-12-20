"""Test exact source-plane ownership against the J16 protected west boundary."""
from fractions import Fraction
from math import gcd
from pathlib import Path
import json
import struct

from east_link_reservations import guards
from j16_p71d_macro_owner_screen import area, nominal_prefix, packed
from next_road_spans import get, polygon

QA = Path("docs/breakwater-docks/qa")
SCALE = 1 << 27


def packed_plane_vertices(face):
    scaled = [tuple(int(Fraction(v) * SCALE) for v in p) for p in face]
    assert [[Fraction(v, SCALE) for v in p] for p in scaled] == [
        list(map(Fraction, p)) for p in face]
    assert all(35 <= x <= 40 and -35 <= z <= -30 and .125 <= y < .5
               for x, y, z in face)
    u, v = [tuple(a-b for a, b in zip(p, scaled[0])) for p in scaled[1:]]
    xn, yn, zn = (u[(i+1) % 3]*v[(i+2) % 3] - u[(i+2) % 3]*v[(i+1) % 3]
                  for i in range(3))
    c = sum(a*b for a, b in zip(scaled[0], (xn, yn, zn)))

    def orientation(a, b, p):
        return (b[0]-a[0])*(p[2]-a[2]) - (b[2]-a[2])*(p[0]-a[0])

    points = set()
    for lo, hi, dz in [(-35, -32, 512), (-32, -30, 256)]:
        # Scaled float32 X step is 512. Z step changes at -32; a Y
        # step of 2 enumerates a superset (.25 and above needs 4).
        ax, az, modulus = xn*512, zn*dz, abs(yn*2)
        g = gcd(ax, modulus)
        h = gcd(az, g)
        if c % h:
            continue
        mz, mx = g//h, modulus//g
        rz = (c//h * pow(az//h, -1, mz)) % mz if mz > 1 else 0
        for z in range(lo*SCALE//dz + (rz-lo*SCALE//dz) % mz, hi*SCALE//dz+1, mz):
            rx = ((c-az*z)//g * pow(ax//g, -1, mx)) % mx if mx > 1 else 0
            for x in range(35*SCALE//512 + (rx-35*SCALE//512) % mx, 40*SCALE//512+1, mx):
                p = (x*512, Fraction(c-ax*x-az*z, yn), z*dz)
                side = [orientation(scaled[i], scaled[(i+1) % 3], p) for i in range(3)]
                if min(side) < 0 < max(side):
                    continue
                exact = tuple(Fraction(n, SCALE) for n in p)
                if all(Fraction(struct.unpack("<f", struct.pack("<f", float(n)))[0]) == n
                       for n in exact):
                    points.add(exact)
    return points


def measure():
    m = json.loads((QA/"j16-p71d-native-macro-capture.json").read_text())
    s = json.loads((QA/"j16-p71d-native-source-capture.json").read_text())
    assert m["old_cap_valid"]
    nominal = polygon([packed(p) for p in nominal_prefix(s).GetGeometryRef(0).GetPoints()][:-1])
    protected = guards("E04", get("R7_2_Traffic_and_Detail_Register.json"))
    protected["old_cap"] = polygon(m["old_cap_footprint_xz"])
    faces = {r["id"]: list(map(tuple, r["world"])) for r in m["faces"]}
    a, b = sorted(set(faces[5632]) & set(faces[5633]))
    c = next(p for p in faces[5633] if p not in (a, b))
    h = tuple((Fraction(x) + Fraction(y))/2 for x, y in zip(a, b))
    points = packed_plane_vertices(faces[5633])
    assert points == {tuple(map(Fraction, p)) for p in (a, b, c, h)}

    def poly(*p):
        return polygon([(float(x), float(z)) for x, _, z in p])

    ahc, bhc = poly(a, h, c), poly(b, h, c)
    east = poly(*faces[5634]).Union(poly(*faces[5635]))
    west = bhc.Union(poly(*faces[5632]))
    safe = west.Union(east)
    assert all(g.IsValid() for g in (nominal, ahc, bhc, east, west, safe))
    keys = ("P71-D", "J16", "old_cap")
    assert ahc.Distance(protected["P71-D"]) < .40 <= safe.Distance(protected["P71-D"])
    assert all(area(safe.Intersection(protected[k])) == 0 for k in keys)
    variants = {}
    for name, g in (("blocked_AHC", ahc), ("safe_BHC", bhc), ("safe_west", west),
                    ("safe_east", east), ("safe_combined", safe)):
        variants[name] = dict(area_m2=g.GetArea(), nominal_overlap_m2=area(nominal.Intersection(g)),
                              outside_nominal_m2=area(g.Difference(nominal)),
                              nominal_missing_m2=area(nominal.Difference(g)),
                              guards={k: dict(clearance_m=g.Distance(protected[k]),
                                              overlap_m2=area(g.Intersection(protected[k])))
                                      for k in keys})
    return dict(scope="offline: no native mount or metre credit", nominal_m2=nominal.GetArea(),
                minimum_p71d_clearance_m=.40, face_id=5633,
                exact_packed_xyz=[list(map(float, p)) for p in sorted(points)],
                variants=variants)


if __name__ == "__main__":
    print(json.dumps(measure(), indent=2))
