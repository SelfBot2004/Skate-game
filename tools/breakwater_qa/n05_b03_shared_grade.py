"""N05 / ACC-B03 / W6-B03 surveyed plan-only geometry and vertical feasibility.

Run from repository root with GDAL Python available. No collider is created.
"""
import argparse
import json
from math import atan2, degrees, dist, hypot
from pathlib import Path

from e03_west_footprint import union
from j17_preflight import authored_at, get, polygon
from next_road_spans import footprint_checks, point
from road_followup_audit import reserve_geometry

TARGET = Path("docs/breakwater-docks/qa/n05-b03-shared-grade-plan.json")
HISTORIC = TARGET.with_name("n05-welfare-link-rejected.json")
ZONE = (139., 148.)
WITNESS = (-182., -38.)
RENDER_WIDTH = 5.5
COMPACT_FEATHER = 3.29
APRON_OUTER = 3.09
PLAN_MAX = .05


def stations(a, b, step):
    n = round((b-a)/step)
    return [a+(b-a)*i/n for i in range(n+1)]


def ease(s):
    q = max(0., min(1., s))
    return q**3*(10.+q*(-15.+6.*q))


def across(center, s):
    a, b = center(s-.12), center(s+.12)
    dx, dz = b[0]-a[0], b[1]-a[1]
    d = hypot(dx, dz)
    return -dz/d, dx/d


def xy(center, s, u):
    px, pz = center(s)
    nx, nz = across(center, s)
    return px+u*nx, pz+u*nz


def band(center, a, b, left, right):
    samples = stations(a,b,.025)
    g = polygon([xy(center,s,left) for s in samples]+[xy(center,s,-right) for s in reversed(samples)])
    if not g.IsValid() or g.IsEmpty():
        raise ValueError(f"Invalid sampled band {a}–{b}")
    return g


def mm(d):
    return round(1000*d,6)


def published_cut_masks(log):
    tag="N05_B03_OLD_CUTS "
    loaded=json.loads(next(row[len(tag):] for row in log.read_text().splitlines() if row.startswith(tag)))
    parts=loaded["cuts_by_id"]
    if loaded["rejected"] or set(parts)!={"N05CampusVerge","N05StoresShedContinuous"}:
        raise ValueError("Published old cuts missing or rejected")
    if not all(parts.values()):
        raise ValueError("A published old formation exported no cuts")
    masks={k:union(v) for k,v in parts.items()}
    if not all(g.IsValid() for g in masks.values()):
        raise ValueError("Invalid exported old mask")
    return masks, {k:len(v) for k,v in parts.items()}


def prove(log):
    data = get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
    features = {r["id"]: r for r in get("Breakwater_Docks_Masterplan_R7_1.json")["items"]}
    roads = {r["id"]:r["stations_m_x_z_y"] for r in data["road_profiles"]}
    roads.update({r["id"]:r["stations_m_x_z_y"] for r in get("R7_4_Integration_and_Stunt_Register.json")["terrain_profile_overrides"]})
    walks = {r["id"]: r["stations_m_x_z_y"] for r in data["walking_and_skate_profiles"]}
    common, widened, land = reserve_geometry()
    common.update(widened["N05"])
    common.pop("N05")
    own = [(k,g,g.GetEnvelope()) for k,g in common.items()]
    names = ["ACC-B03","W6-B03"]
    reserve = common[names[0]].Union(common[names[1]])
    raw_center = lambda s: authored_at(roads["N05"],s)[0]
    raw = band(raw_center,*ZONE,COMPACT_FEATHER,COMPACT_FEATHER)
    asphalt = band(raw_center,*ZONE,RENDER_WIDTH/2,RENDER_WIDTH/2)
    kerb = band(raw_center,*ZONE,RENDER_WIDTH/2+.16,RENDER_WIDTH/2+.16)
    footprint_classes = {}
    for n in names:
        g = common[n]
        conflict = [s for s in stations(*ZONE,.025)[:-1] if g.Distance(band(raw_center,s,s+.025,COMPACT_FEATHER,COMPACT_FEATHER))<.4]
        footprint_classes[n] = {
            "compact_formation_overlap_m2":round(raw.Intersection(g).GetArea(),9),
            "asphalt_overlap_m2":round(asphalt.Intersection(g).GetArea(),9),
            "kerb_envelope_overlap_m2":round(kerb.Intersection(g).GetArea(),9),
            "under_0_4m_compact_feather_chainage_m":[round(min(conflict),3),round(max(conflict)+.025,3)],
        }

    # Road does not cross the protected trail. Ease its carriageway away from
    # the reserved side, while reserving an optional pedestrian apron datum.
    def offset(s):
        return .75*ease((s-135.)/6.)*(1.-ease((s-143.25)/4.5))

    def shifted(s):
        x,z = raw_center(s)
        nx,nz = across(raw_center,s)
        return x+offset(s)*nx,z+offset(s)*nz

    def extents(s):
        left=COMPACT_FEATHER+(3.58-COMPACT_FEATHER)*(1.-ease((s-135.)/4.))+(5.36-COMPACT_FEATHER)*ease((s-144.)/4.)
        right=COMPACT_FEATHER+(3.58-COMPACT_FEATHER)*(1.-ease((s-135.)/4.)+ease((s-144.)/4.))
        return left,right

    def trial_band(fn, axis):
        return polygon([xy(fn,s,q[0]) for s,q in axis]+[xy(fn,s,-q[1]) for s,q in reversed(axis)])

    axis=[(s,extents(s)) for s in stations(135.,149.,.025)]
    trial=trial_band(shifted,axis)
    # Avoid the short reverse bend by continuing the exact same .75m offset
    # that the current published Stores→Shed reaches at s158.50.
    def continuous_east(s):
        x,z=raw_center(s)
        nx,nz=across(raw_center,s)
        d=.75*ease((s-135.)/6.)
        return x+d*nx,z+d*nz

    def extents_published_east(s):
        if s<148.:
            return extents(s)
        t=max(0.,min(1.,(s-153.25)/4.75))
        k=t*t*(3.-2.*t)
        return (5.36+(3.29-5.36)*k,3.58+(3.29-3.58)*k)

    longer_axis=[(s,extents_published_east(s)) for s in stations(135.,158.75,.025)]
    continuous=trial_band(continuous_east,longer_axis)
    if not continuous.IsValid() or not land.Contains(continuous):
        raise ValueError("Long blended variant is not a valid in-land band")
    continuous_near=footprint_checks(continuous,own,4.)
    if not trial.IsValid():
        raise ValueError("Invalid asymmetric feather transition")
    nearer=footprint_checks(trial,own,4.)
    if not land.Contains(trial):
        raise ValueError("Trial off terrain")

    # Both survey routes already meet at the B03 mouth. Preserve the existing
    # entrance datum and avoid classifying the entire 2m owned ribbon as new.
    gate=tuple(features["ACC-B03"]["points"][-1])
    edge_s=min(stations(139.,148.,.005),key=lambda s:dist(xy(shifted,s,-APRON_OUTER),gate))
    shoulder=xy(shifted,edge_s,-APRON_OUTER)
    road_y=authored_at(roads["N05"],edge_s)[1]
    edge_y=road_y-.02*(RENDER_WIDTH/2-.12)
    standard_top=edge_y+.12+.015*(APRON_OUTER-RENDER_WIDTH/2-.16)
    gate_y=walks["ACC-B03"][-1][3]
    if gate_y!=walks["W6-B03"][0][3]:
        raise ValueError("B03 entrance datums disagree")
    # Binary search for the exact crossing of the sampled protected footprint
    # on the short hypothetical connector centreline. This is not a traffic crossing.
    if not reserve.Contains(point(gate)) or reserve.Intersects(point(shoulder)):
        raise ValueError("Pedestrian spur would not start inside and end outside the retained reserve")
    lo,hi=0.,1.
    for _ in range(55):
        t=(lo+hi)/2
        p=tuple(a+(b-a)*t for a,b in zip(gate,shoulder))
        if reserve.Contains(point(p)):lo=t
        else:hi=t
    boundary=tuple(a+(b-a)*((lo+hi)/2) for a,b in zip(gate,shoulder))
    run=dist(boundary,shoulder)
    # A zero-slope cubic end taper peaks at 1.5× the mean rise/run.
    floor_limit=gate_y+PLAN_MAX*run/1.5
    lower_top=min(standard_top,floor_limit)

    delta_heading=0.
    min_radius=float("inf")
    for s in stations(135.,149.,.025):
        u,v=across(shifted,s),across(raw_center,s)
        delta_heading=max(delta_heading,abs(degrees(atan2(u[0]*v[1]-u[1]*v[0],u[0]*v[0]+u[1]*v[1]))))
        a,b,c=shifted(s-.12),shifted(s),shifted(s+.12)
        area2=abs((b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]))
        if area2>1e-9:
            min_radius=min(min_radius,dist(a,b)*dist(b,c)*dist(c,a)/(2*area2))

    old_masks,cut_counts=published_cut_masks(log)
    old=old_masks["N05CampusVerge"].Union(old_masks["N05StoresShedContinuous"])
    anchors=json.loads(Path("examples/breakwater_r74/n05_stores_join/protected_witnesses.json").read_text())
    classes={"in_old_existing_owner":0,"outside_old_inside_trial_work":0,"outside_old_and_trial_immutable":0,
             "inside_continuous_transition_alternative":0,
             "outside_all_geometric_support_does_not_mean_empty_native":True}
    b03_points={tuple(p) for n in names for p in anchors[n]}
    for a in b03_points:
        q=point(a)
        if not reserve.Contains(q):
            raise ValueError(f"Former B03 witness outside surveyed reserve: {a}")
        if continuous.Intersects(q):
            classes["inside_continuous_transition_alternative"]+=1
        if old.Intersects(q):
            classes["in_old_existing_owner"]+=1
        elif trial.Intersects(q):
            classes["outside_old_inside_trial_work"]+=1
        else:
            classes["outside_old_and_trial_immutable"]+=1
    p=point(WITNESS)
    previous=json.loads(HISTORIC.read_text())["native"]["error_examples"][0]
    if previous[1:4]!=["W6-B03","(-182.0, -38.0)",[]] or not common["W6-B03"].Contains(p):
        raise ValueError("The original rejected witness no longer has the expected class")
    return {
      "status":"PLAN_ONLY_N05_B03_HELD_NO_METRES_NO_NEW_COLLISION",
      "target_chainage_m":list(ZONE),
      "sample_step_m":.025,
      "footprints":footprint_classes,
      "separate_compact_alignment":{
        "lateral_offset_peak_m":.75,"outbound_easing_s_m":[135.,141.],"return_easing_s_m":[143.25,147.75],
        "formation_side_width_taper_m":{"old_verge_left_right":[3.58,3.58],"compact_left_right":[3.29,3.29],"old_stores_left_right":[5.36,3.58]},
        "maximum_tangent_delta_deg":round(delta_heading,6),
        "tightest_sampled_radius_m":round(min_radius,6),
        "nominal_10_mph_lateral_accel_mps2":round(4.4704**2/min_radius,6),
        "clearances_m":{n:round(d,6) for d,n in nearer},
        "all_guard_margins_at_least_0_4m":bool(nearer) and nearer[0][0]>=.4,
        "limits":"Sampled asymmetric feather taps match original approach widths at both wings. Not a native formation/cap test or approval of the lateral curve."
      },
      "continuous_transition_alternative":{
        "local_design_chainage_m":[135.,158.75],
        "required_existing_stores_reprofile":True,
        "eastern_alignment_matches_existing_at_s158_75":True,
        "clearances_m":{n:round(d,6) for d,n in continuous_near},
        "all_guard_margins_at_least_0_4m":bool(continuous_near) and continuous_near[0][0]>=.4,
        "historical_puncture_clearance_m":round(continuous.Distance(p),6),
        "limits":"May avoid a second tight curve by touching more predecessor-owned geometry. Separate proposal, not sufficient for publishing or substituting any old traversable support."
      },
      "pedestrian_spur_datum":{
        "not_a_road_crossing":True,
        "retained_gate_xz_m":list(gate),"retained_gate_y_m":gate_y,
        "projected_apron_station_m":round(edge_s,4),"apron_edge_xz_m":[round(v,6) for v in shoulder],
        "road_asphalt_edge_y_m":round(edge_y,6),
        "outside_reserve_run_m":round(run,6),
        "retained_reserve_boundary_xz_m":[round(v,6) for v in boundary],
        "stock_top_y_m":round(standard_top,6),"stock_top_peak_cubic_grade_percent":round(150.*(standard_top-gate_y)/run,6),
        "target_local_gradient_percent":100*PLAN_MAX,
        "derived_max_apron_y_m":round(lower_top,6),
        "remaining_height_above_asphalt_edge_mm":mm(lower_top-edge_y),
        "minimum_descent_from_stock_top_mm":mm(standard_top-lower_top),
        "limits":"A centreline grade bound only; 2m width, both sides of entrance, low point drainage, crossfall and exact native support remain unverified. No turning, kerb opening or legal compliance inferred."
      },
      "ownership_and_rejected_witness":{
        "exact_published_cut_parts":cut_counts,
        "exact_published_formation_areas_m2":{k:round(v.GetArea(),6) for k,v in old_masks.items()},
        "unique_B03_reservation_witnesses":len(b03_points),
        "witness_footprint_classes":classes,
        "historical_inside_old_formation":bool(old.Intersects(p)),
        "historical_clearance_to_old_formation_m":round(old.Distance(p),6),
        "historical_xz_m":list(WITNESS),"inside_W6_B03":True,"inside_ACC_B03":bool(common["ACC-B03"].Contains(p)),
        "distance_to_candidate_compact_works_m":round(trial.Distance(p),6),
        "historical_baseline_hit":None,
        "historical_rejected_candidate_hit":{"owner":previous[4][0],"y_m":previous[4][1]},
        "native_required":"Check both directions and layered ray lists against the current mounted baseline. Preserve zero hits at old-empty outside-ownership columns, including the historical puncture if still empty; otherwise preserve exact current canonical hit and verify the historical pin is untouched. Never authorize a new macro hit by labelling an unrelated point as road."
      }
    }


if __name__ == "__main__":
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("published_cuts_log", type=Path)
    cli.add_argument("--verify",action="store_true")
    a=cli.parse_args()
    report=json.dumps(prove(a.published_cuts_log),indent=2)+"\n"
    if a.verify:
        if TARGET.read_text()!=report:
            raise SystemExit("N05/B03 preflight evidence differs")
    else:
        print(report,end="")
