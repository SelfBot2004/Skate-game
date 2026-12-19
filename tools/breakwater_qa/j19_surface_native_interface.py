"""Check the exported closed pad against the retained E05 footprint and exact topology."""
import json
import math
from pathlib import Path

from j19_surface_export import SURFACE, PORTAL_INSET, cross, pnt
from j17_preflight import get
from next_road_spans import geometry, polygon


def verify(surface):
    assert surface["status"]=="CLOSED_J19_SHARED_GRADE_PAD_ONLY"
    assert surface["preview_inset_m"]==PORTAL_INSET and len(surface["portals"])==3
    assert surface["winding"]=="X_Z_CCW_GODOT_CLOCKWISE_TOP"
    projected=polygon(surface["formation_xz"])
    assert projected.IsValid()
    profiles={q["id"]:q["stations_m_x_z_y"] for q in get("Breakwater_Docks_R7_1_Terrain_and_Levels.json")["road_profiles"]}
    e05=geometry(profiles["E05"],11.,29.,6.11,6.11,.05)
    overlap=projected.Intersection(e05).GetArea()
    gap=projected.Distance(e05)
    if overlap>1e-8 or gap<.04:
        raise ValueError(f"Retained E05 facade interference: {overlap} m² overlap, {gap} m gap.")
    expansion=projected.Buffer(.000001)
    vertex_heights={}
    covered=0.
    count=0
    portals=set()
    for k,m in surface["portals"].items():
        x,z=m["preview_xz"]
        x0,z0=m["xz"]
        assert math.isclose(math.hypot(x-x0,z-z0),PORTAL_INSET,abs_tol=1e-8)
        assert m["road"] in {"E03","E05"} and len(m["height_samples"])==13
        portals.add(k)
    for region,record in surface["regions"].items():
        vertices=record["vertices"]
        assert len(vertices)>0 and len(vertices)%3==0
        for i in range(0,len(vertices),3):
            face=vertices[i:i+3]
            xz=[(x,z) for x,y,z in face]
            measure=cross(*xz)*.5
            assert measure>0 and all(math.isfinite(v) for p in face for v in p)
            covered+=measure
            count+=1
            for x,y,z in face:
                k=x,z
                if k not in vertex_heights:
                    assert expansion.Contains(pnt(k)), (region,k)
                    vertex_heights[k]=y
                else:
                    assert vertex_heights[k]==y
    assert abs(covered-projected.GetArea())<2e-5
    return {"tests":"PASS","triangles":count,"native_macro_formation_gap_to_old_E05_mm":round(gap*1000,6),
            "physical_xz_overlap_old_E05_m2":round(overlap,8),"native_pad_area_m2":round(covered,6),
            "exact_repeated_XZ_y_vertices":count*3-len(vertex_heights),"portal_names":sorted(portals)}

if __name__=="__main__":
    print(json.dumps(verify(json.loads(SURFACE.read_text())),indent=2))
