"""Check the entire macro T-junction band against the widened original capture."""
import json
from fractions import Fraction

from n04_va_y04_s81_relocated_rim import QA
from n04_va_y04_s81_strict_middle_exact import boxes, cut, face, geom_area, rect


def read(name):
    return json.loads((QA/f"n04-va-y04-s81-{name}.json").read_text())


def run():
    before=read("wider-source-native")
    catch=read("lower-catchment-native")
    faces=before["native_triangles"]["MacroFormationCollision"]
    source=catch["native_triangles"]
    assert not catch["failures"] and catch["checks"]==245 and len(catch["perimeter"])==220
    assert catch["locked_gate_native_hits"]==10 and catch["original_held_panel_native_hits"]==12
    assert before["perimeter"]==catch["perimeter"]
    local_ids=[18,19,20]
    selected=[source["MacroFormationCollision"].index(faces[i]) for i in local_ids]
    band=face([faces[18][1],faces[19][1],faces[19][2]])
    band_bbox=rect(band)
    band_area=geom_area(band)
    expected=read("lower-gap")["exact_whole_triangle_area_m2"]
    assert band_area==Fraction(expected)
    # A window larger than all source A/T/B vertices; exact original triangles
    # captured outside the box are not interpreted as exhaustive coverage there.
    assert (-85.25<band_bbox[0]<band_bbox[1]<-80.15 and
            219.95<band_bbox[2]<band_bbox[3]<220.75)
    coverage={}
    for key,all_faces in source.items():
        overlap=Fraction()
        n=0
        for coords in all_faces:
            tri=face(coords)
            if geom_area(tri) and boxes(band_bbox,rect(tri)):
                n+=1
                overlap+=geom_area(cut(band,tri))
        coverage[key]=dict(faces=len(all_faces),candidate_pairs=n,
                           positive_area_m2=str(overlap))
    return dict(scope="EXACT_CAPTURED_FLOOR_OWNERS_NOT_A_WELD",credit_m=0,
                source_ids_local=local_ids,source_ids_in_wider=selected,
                covered_window=[-85.25,219.95,-80.15,220.75],old_perimeter_pair_count=220,
                exact_band_area_m2=str(band_area),coverage_by_captured_owner=coverage)


if __name__=="__main__":
    print(json.dumps(run(),indent=2))
