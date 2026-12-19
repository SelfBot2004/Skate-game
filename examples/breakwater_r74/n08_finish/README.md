# N08 north wearing-course trial

Open N08RoadFinishQA.tscn. The existing N08 west-shift north road receives a 64.50m material-only finish between s88.75 and s153.25. UV2 is checked against the exact native station/offset rectangle before applying any material. Weathered shoulder tone, road grit, subtle wheel polish, and hand-selected utility/pothole reinstatement patterns use the existing asphalt material and Asphalt033 textures documented in art/bd04/asphalt033/SOURCE.md. The five repair details use separate positions, widths, lengths and orientations; texture scale mixing and world-space macro variation avoid texture loops across the carriageway.

No mesh, registered lamp, kerb, drain, grade, painted crossing, traffic marking, physical cap or collision is added, altered or removed. There is no parallax, geometric pothole, or deliberately stand-off surface that could z-fight or interfere with skate contact. The shader changes only the existing asphalt material; road metrage is unchanged. PC49 and PC24 remain held. No approval for the playable build, stock rider, rendered appearance, or Android device is implied.

    python3 tools/breakwater_qa/n08_finish_screen.py
    godot --headless --path . --script tests/n08_road_finish_gate.gd
