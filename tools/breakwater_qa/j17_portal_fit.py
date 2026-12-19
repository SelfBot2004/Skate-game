"""Screen an eased crown field for the held J17 pad; does not change its mesh."""
import argparse
import json
import math
from pathlib import Path
from osgeo import ogr
from j17_grade_fixture import build
from j17_preflight import get
from j17_turn_screen import add, dot, left, polygon, unit

TARGET = Path("docs/breakwater-docks/qa/j17-portal-fit.json")
# Diagnostic thresholds only, not a standard or evidence of ride readiness.
MAX_SLOPE = .04
FD = .001


def authored_at(rows, s):
    """Match e02_center_at / e03_j17_approach_center_at interpolation."""
    for i, (a, b) in enumerate(zip(rows, rows[1:])):
        if s > b[0] and i < len(rows)-2:
            continue
        prev, nex = rows[max(0, i-1)], rows[min(len(rows)-1, i+2)]
        ds = b[0]-a[0]
        t = max(0., min(1., (s-a[0])/ds))
        pos = []
        for j in (1,2):
            da = (b[j]-prev[j])*ds/(b[0]-prev[0])
            db = (nex[j]-a[j])*ds/(nex[0]-a[0])
            pos.append((2*t**3-3*t*t+1)*a[j]+(t**3-2*t*t+t)*da
                       +(-2*t**3+3*t*t)*b[j]+(t**3-t*t)*db)
        return tuple(pos), a[3]+t*(b[3]-a[3])
    raise ValueError("Empty road profile")


def crown(u):
    # _n02_crown_at shared by E02/E03's road generators.
    d, k = abs(u), .24
    return .02*(d*d/(2*k) if d < k else d-k*.5)


def smooth(x):
    t = max(0., min(1., x))
    return t*t*(3-2*t)


def round_record(obj):
    if isinstance(obj, dict):
        return {k: round_record(v) for k,v in obj.items()}
    if isinstance(obj, list):
        return [round_record(v) for v in obj]
    return round(obj, 7) if isinstance(obj, float) else obj


def run():
    f = build()
    origin = f["origin_xzy_m"]
    grad = f["gradient_xz"]
    raw = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]
    overlay = get("R7_4_Integration_and_Stunt_Register.json")["terrain_profile_overrides"]
    profiles = {x["id"]: x["stations_m_x_z_y"] for x in raw}
    profiles.update({x["id"]: x["stations_m_x_z_y"] for x in overlay if x["id"] == "E02"})
    rim = polygon(f["outline_xz"])
    def plane(p):
        return origin[2] + dot(add(p, origin[:2], -1.), grad)
    portals, records = [], {}
    for label, obj in f["portals"].items():
        p, d, width = obj["xz"], obj["inward_xz"], obj["half_width_m"]
        track, s = profiles[obj["road"]], obj["chainage_m"]
        source, sy = authored_at(track, s)
        before, y0 = authored_at(track, s-.001)
        after, y1 = authored_at(track, s+.001)
        sign = -1. if label == "north" else 1.
        tangent = unit(add(after, before, -1.))
        tangent = tuple(sign*x for x in tangent)
        v0, v1 = abs(y1-sy), abs(sy-y0)
        assert abs(v0-v1) < 1e-7, "one-sided grade differs; pick the actual approach side"
        slope = sign*(y1-y0)/math.dist(before, after)
        transverse = left(d)
        probes = [i*width/20 for i in range(-20,21)]
        plan_gaps = [math.dist(add(p, transverse,u), add(source,left(tangent),u)) for u in probes]
        offsets = [plane(add(p, transverse,u)) - (sy-crown(u)) for u in probes]
        records[label] = dict(authored_centre_xz_error_m=math.dist(p,source),
                              max_cross_section_xz_error_m=max(plan_gaps),
                              heading_error_deg=math.degrees(math.acos(min(1.,max(-1.,dot(tangent,d))))),
                              surveyed_centre_height_delta_m=plane(p)-sy,
                              plane_over_source_edge_m=[offsets[0],offsets[-1]],
                              plane_inward_grade_pct=dot(d,grad)*100,
                              authored_inward_grade_pct=slope*100)
        portals.append((label,p,d,transverse,width,sy,slope))
    xmin,xmax,zmin,zmax = rim.GetEnvelope()
    samples = []
    for ix in range(math.floor(xmin/.08),math.ceil(xmax/.08)+1):
        for iz in range(math.floor(zmin/.08),math.ceil(zmax/.08)+1):
            point = (ix*.08+.013, iz*.08+.031)
            g = ogr.Geometry(ogr.wkbPoint); g.AddPoint_2D(*point)
            if rim.Contains(g):
                samples.append(point)
    results = []
    for scheme,length in ([("additive", x) for x in (2.,3.,4.,5.)]
                          + [("normalized", x) for x in (3.,4.,5.,6.,8.)]):
        def sample(p):
            base, active = plane(p), 0
            adjustment, total = 0., 1.
            for _,o,d,t,w,sy,m in portals:
                rel = add(p,o,-1.)
                s,u = dot(rel,d), dot(rel,t)
                local_y = sy + m*s - crown(u)
                if scheme == "normalized":
                    # Inverse-square portal-distance partition: preserves the
                    # local surface and first derivative at its terminal face,
                    # while normalizing shared influence in the interior.
                    if abs(s) < 1e-8:
                        return local_y, 1
                    wgt = (max(0., length-abs(s))/abs(s))**2
                    total += wgt
                    adjustment += wgt*(local_y-base)
                    active += int(wgt>0)
                    continue
                # Plans taper outside the portal width over 0.85m, on the
                # shared pavement only. No extension into reserve geometry.
                wgt = (1-smooth(s/length))*(1-smooth((abs(u)-w)/.85))
                if wgt > 0:
                    active += 1
                    adjustment += wgt*(local_y-base)
            return base + adjustment/total, active
        peak_slope, peak_overlap, peak_seam = 0., 0, 0.
        peak_tangent = 0.
        steepest = None
        for p in samples:
            _, n = sample(p)
            peak_overlap = max(peak_overlap,n)
            dx = (sample(add(p,(FD,0.)))[0]-sample(add(p,(-FD,0.)))[0])/(2*FD)
            dz = (sample(add(p,(0.,FD)))[0]-sample(add(p,(0.,-FD)))[0])/(2*FD)
            if math.hypot(dx,dz) > peak_slope:
                peak_slope = math.hypot(dx,dz)
                steepest = list(p)
        for _,o,d,t,w,sy,m in portals:
            for i in range(-20,21):
                u = i*w/20
                p = add(o,t,u)
                y = sample(p)[0]
                peak_seam = max(peak_seam,abs(y-(sy-crown(u))))
                peak_tangent = max(peak_tangent,abs((sample(add(p,d,FD))[0]-y)/FD-m))
        results.append(dict(scheme=scheme, collar_length_m=length,max_sampled_slope_pct=peak_slope*100,
                            steepest_xz_m=steepest, peak_concurrent_collars=peak_overlap, max_portal_vertical_error_m=peak_seam,
                            max_portal_inward_grade_error_pct=100*peak_tangent,
                            passes_height_screen=peak_slope<=MAX_SLOPE and (scheme=="normalized" or peak_overlap==1)
                            and peak_seam<1e-6 and peak_tangent<.0001))
    return round_record(dict(status="HEIGHT_SCREEN_ONLY_JUNCTION_HELD",
        xz_weld_approved=False, sampled_points=len(samples), base_formation=records, trials=results,
        scope="Sampled analytic height on existing outline. Vertical checks at equal relative offsets, not same X/Z; no mesh seam, kerb grade, wheel, drainage, or route approval."))


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--verify", action="store_true")
    args = cli.parse_args()
    out = json.dumps(run(),indent=2) + '\n'
    if args.verify and TARGET.read_text() != out:
        raise SystemExit("J17 portal screen does not reproduce")
    print(out,end="")
