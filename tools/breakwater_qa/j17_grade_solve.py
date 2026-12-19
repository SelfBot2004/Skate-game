"""A bounded, analytic interior-grade solve for the aligned closed J17 plan."""
import argparse
import json
import math
from pathlib import Path

import numpy as np
from osgeo import ogr
from scipy.optimize import linprog

from j17_grade_fixture import build
from j17_portal_fit import authored_at, crown
from j17_preflight import get, line
from j17_turn_screen import polygon

TARGET = Path("docs/breakwater-docks/qa/j17-grade-solve.json")
RADIUS = 5.
MASK = .55
SIGMA = 1.0
LIMIT = .04


def portal_jets(f):
    rows = {x["id"]:x["stations_m_x_z_y"] for x in
            get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]}
    for x in get("R7_4_Integration_and_Stunt_Register.json")["terrain_profile_overrides"]:
        if x["id"] == "E02":
            rows[x["id"]] = x["stations_m_x_z_y"]
    for label, port in f["portals"].items():
        s = port["chainage_m"]
        a, y0 = authored_at(rows[port["road"]],s-.001)
        b, y1 = authored_at(rows[port["road"]],s+.001)
        m = (y1-y0)/math.dist(a,b)*(-1. if label=="north" else 1.)
        yield label, np.array(port["xz"]), np.array(port["inward_xz"]), port["half_width_m"], port["datum_y_m"], m


def sample_inside(rim, step, phase):
    x0,x1,z0,z1 = rim.GetEnvelope()
    point = ogr.Geometry(ogr.wkbPoint)
    samples = []
    for ix in range(math.floor(x0/step), math.ceil(x1/step)+1):
        for iz in range(math.floor(z0/step), math.ceil(z1/step)+1):
            p = (ix+phase[0])*step, (iz+phase[1])*step
            point.SetPoint_2D(0,*p)
            if rim.Contains(point):
                samples.append(p)
    return np.asarray(samples)


def fields(p, origin, gradient, jets, centres):
    plane = origin[2] + (p-origin[:2]) @ gradient
    val, weights, axis = [], [], []
    for _,q,d,_,y,m in jets:
        s = (p-q) @ d
        u = np.abs((p-q) @ np.array([-d[1],d[0]]))
        c = .02*np.where(u<.24, u*u/.48, u-.12)
        val.append(y+m*s-c)
        axis.append(s)
        weights.append((np.maximum(0.,RADIUS-np.abs(s))/np.maximum(np.abs(s),1e-12))**2)
    weights, axis, val = np.array(weights), np.array(axis), np.array(val)
    blended = (plane+np.sum(weights*val,axis=0))/(1+np.sum(weights,axis=0))
    # Exact portal branch; masks have double zeros to preserve value and
    # gradient regardless of fitted interior coefficients.
    exact = np.abs(axis)<1e-10
    for v, hit in zip(val,exact):
        blended[hit] = v[hit]
    mask = np.prod(axis**2/(axis**2+MASK**2), axis=0)
    norm2 = np.sum((p[:,None,:]-centres[None,:,:])**2,axis=2)
    basis = mask[:,None]*np.exp(-norm2/(2*SIGMA**2))
    return blended,basis


def slopes(p, evaluate, h=.0005):
    return [tuple((b-a)/(2*h) for a,b in zip(
        evaluate(p-shift),evaluate(p+shift))) for shift in np.eye(2)*h]


def chord_witness(jets, rim):
    points, heights, labels = [], [], []
    for name,q,d,w,y,_ in jets:
        for u in np.linspace(-w,w,201):
            points.append(q+u*np.array([-d[1],d[0]]))
            heights.append(y-crown(u))
            labels.append(name)
    p,h = np.array(points),np.array(heights)
    distances = np.linalg.norm(p[:,None,:]-p[None,:,:],axis=-1)
    ratio = np.abs(h[:,None]-h[None,:])/np.maximum(distances,1e-15)
    # Tiny numerical buffer only for admitting portal endpoints on the rim.
    accepted = rim.Buffer(.000001)
    for pair in np.argsort(-ratio,axis=None):
        i,j = np.unravel_index(pair,ratio.shape)
        if i<j and accepted.Contains(line([p[i],p[j]])):
            return dict(portal_pair=[labels[i],labels[j]], xz_m=[p[i].tolist(),p[j].tolist()],
                        separation_m=round(float(distances[i,j]),7),
                        minimum_peak_implied_pct=round(float(100*ratio[i,j]),7))
    raise ValueError("No chord witness")


def fit(edge_constraints=True):
    f = build(True)
    jets = tuple(portal_jets(f))
    rim = polygon(f["outline_xz"])
    origin = np.array(f["origin_xzy_m"])
    gradient = np.array(f["gradient_xz"])
    centres = sample_inside(rim,1.4,(.123,.271))
    evaluate = lambda pts: fields(pts, origin, gradient, jets, centres)
    # Interior-only constraints miss narrow peaks at the small fillet.
    # Add an independent edge chain and let the solver see it explicitly.
    ring = np.array(f["outline_xz"])
    edge_samples = []
    for a,b in zip(ring,np.roll(ring,-1,axis=0)):
        nedge = max(1, math.ceil(np.linalg.norm(b-a)/.06))
        edge_samples.extend(np.linspace(a,b,nedge,endpoint=False))
    edge_samples = np.array(edge_samples)
    fit_points = sample_inside(rim,.19,(.277,.619))
    if edge_constraints:
        fit_points = np.concatenate([fit_points, edge_samples])
    # Extreme slope is approximated with 16 equally spaced projections.
    # Use independent exact gradient magnitudes for the acceptance screen.
    deriv = slopes(fit_points,evaluate)
    n = len(centres)
    matrices, limits = [], []
    for angle in np.arange(16)*math.tau/16:
        c,s = math.cos(angle),math.sin(angle)
        base = deriv[0][0]*c+deriv[1][0]*s
        basis = deriv[0][1]*c+deriv[1][1]*s
        matrices.append(np.column_stack([basis,-np.ones(len(fit_points))]))
        limits.append(-base)
    result = linprog([0.]*n+[1.], A_ub=np.vstack(matrices),b_ub=np.concatenate(limits),
                     bounds=[(-.2,.2)]*n+[(0.,None)],method="highs")
    if not result.success:
        raise ValueError(result.message)
    coeff = np.round(result.x[:-1],11)
    verify = []
    for step,phase in [(.055,(.013,.171)),(.055,(.557,.683))]:
        points = sample_inside(rim,step,phase)
        derivative = slopes(points,evaluate)
        ds = [x+b@coeff for x,b in derivative]
        slopes_true = np.hypot(*ds)
        i = int(np.argmax(slopes_true))
        verify.append(dict(points=len(points),max_sampled_slope_pct=round(float(slopes_true[i]*100),7),
                           steepest_xz_m=points[i].tolist(), over_limit=int(np.count_nonzero(slopes_true>LIMIT))))
    ds = [x+b@coeff for x,b in slopes(edge_samples,evaluate)]
    magnitudes = np.hypot(*ds)
    i = int(np.argmax(magnitudes))
    verify.append(dict(points=len(edge_samples), max_sampled_slope_pct=round(float(magnitudes[i]*100),7),
                       steepest_xz_m=edge_samples[i].tolist(), over_limit=int(np.count_nonzero(magnitudes>LIMIT)),
                       location="fitted_boundary_grid" if edge_constraints else "unfitted_boundary_grid"))
    yerr=0.
    graderr=0.
    for _,p,d,w,y,m in jets:
        transverse = np.array([-d[1],d[0]])
        u = np.linspace(-w,w,101)
        pts = p + u[:,None]*transverse
        yy, bb = evaluate(pts)
        yerr = max(yerr,float(np.max(np.abs(yy+bb@coeff-(y-np.array([crown(v) for v in u]))))))
        dt = .00001
        ep,eb = evaluate(pts+d*dt)
        em,ea = evaluate(pts-d*dt)
        graderr = max(graderr,float(np.max(np.abs(((ep+eb@coeff)-(em+ea@coeff))/(2*dt)-m))))
    return dict(status="ANALYTIC_SCREEN_PASSED_HELD" if all(x["over_limit"]==0 for x in verify)
                and yerr<1e-8 and graderr<1e-5 else "ANALYTIC_SCREEN_REJECTED_HELD",
                grid_fit_points=len(fit_points), projected_fit_peak_pct=round(float(result.fun*100),7),
                slope_limit_pct=100*LIMIT, edge_constraints=edge_constraints,
                portal_chord_witness=chord_witness(jets,rim),
                radius_m=RADIUS, basis_sigma_m=SIGMA, mask_distance_m=MASK,
                max_portal_height_error_m=round(yerr,11),max_portal_gradient_error_pct=round(graderr*100,10),
                verification=verify, centres=centres.tolist(), coefficients_m=coeff.tolist(),
                limits="Screen at tested samples only; continuous slope, seams, drainage, cap and wheel behaviour are not verified. No mesh or live route.")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--verify",action="store_true")
    cli.add_argument("--interior-only",action="store_true")
    args = cli.parse_args()
    out = json.dumps(fit(not args.interior_only),indent=2)+"\n"
    if args.verify and out != TARGET.read_text():
        raise SystemExit("J17 grade solve does not reproduce")
    print(out,end="")
