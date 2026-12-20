"""Construct the candidate K3-18 approach; do not install it into PC18."""
import json
import math
from struct import pack, unpack

from e05_pc18_approach_bounds import screen, get, project, authored_at

T = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
R = next(r["stations_m_x_z_y"] for r in T["road_profiles"] if r["id"] == "E05")
K = next(r for r in get("Breakwater_Docks_Masterplan_R7_1.json")["items"] if r["id"] == "K3-18")
a, b = K["points"][-3:-1]
dx, dz = ((y-x)/math.dist(a, b) for x, y in zip(a, b))
G = T["grid"]
L = 1.58


def macro(p):
    q = [(v-G[f"{ax}_origin"])/G["step"] for ax, v in zip(("x", "z"), p)]
    i, j = map(math.floor, q)
    f, g = q[0]-i, q[1]-j
    w = G["rows_z_cols_x"]
    a, b, c, d = w[j][i], w[j][i+1], w[j+1][i], w[j+1][i+1]
    return a+(b-a)*f+(c-a)*g if f+g<=1 else d+(c-d)*(1-f)+(b-d)*(1-g)


def roadheight(p):
    off, s, _ = project(R, p)
    d = min(3.28, max(0., 41.035-s, s-45.225))
    v = .12/2.73
    rise = v*d*d/1.10 if d<.55 else (.12-v*(3.28-d)**2/1.10 if d>2.73 else v*(d-.275))
    return authored_at(R, s)[1]-.0676+rise+max(off-3.66, 0)*.015


def make(track, w):
    p = track["edge_xz"]
    def at(t):
        return p[0]+t*dx, p[1]+t*dz
    y0, y1 = roadheight(p), macro(at(L))
    m0 = (y0-roadheight(at(-.0001)))/.0001
    m1 = (macro(at(L+.0001))-y1)/.0001
    c = (y1-y0-.5*w*(m0+m1))/(L-w)

    def vertex(s):
        if s<w:
            y = y0+m0*s+(c-m0)*s*s/(2*w)
        elif s>L-w:
            y = y1-m1*(L-s)-(c-m1)*(L-s)**2/(2*w)
        else:
            y = y0+.5*w*(m0+c)+c*(s-w)
        return (*at(s), y)
    return vertex


def grad(p, q, r):
    ax, az, ay = (q[i]-p[i] for i in range(3))
    bx, bz, by = (r[i]-p[i] for i in range(3))
    det = ax*bz-bx*az
    x, z = (ay*bz-by*az)/det, (ax*by-bx*ay)/det
    return math.hypot(x,z), x*dx+z*dz, x*(-dz)+z*dx, abs(det)*.5


def summary(vals):
    return dict(faces=len(vals), peak_gradient=max(vals), peak_longitudinal=max(abs(x[1]) for x in vals),
                peak_cross=max(abs(x[2]) for x in vals), over_5_3pct=sum(x[0]>.053 for x in vals),
                min_projected_face_area_m2=min(x[3] for x in vals))


def grade():
    tracks = screen()["sides"]["negative"]["tracks"]
    results = []
    for w in [.05,.1,.15,.2,.25]:
        rows = [[make(t,w)(j*.01) for j in range(159)] for t in tracks]
        packed = [[unpack("<fff", pack("<fff", *v)) for v in row] for row in rows]
        profiles = []
        for strips in (rows, packed):
            vals = []
            for i, (f,g) in enumerate(zip(strips,strips[1:])):
                for j in range(158):
                    a,b,c,d = f[j], f[j+1], g[j], g[j+1]
                    for which, z in enumerate((grad(a,b,c), grad(b,d,c))):
                        vals.append((*z,i,j,which))
            profiles.append(summary(vals))
        results.append(dict(ramp_length_m=w, authored=profiles[0], binary32=profiles[1]))
    assert [r["authored"]["over_5_3pct"] for r in results]==[0,0,0,2462,11475]
    return dict(scope="OFFLINE_GRADE_KERNEL_NO_SEAM_COLLISION_OR_CREDIT", run_m=L, results=results)


if __name__=="__main__":
    print(json.dumps(grade(), sort_keys=True, indent=2))
