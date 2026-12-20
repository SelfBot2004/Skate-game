extends "res://examples/breakwater_r74/n04_va_y04_integrated/closed_path_grade.gd"
## Actively fail closed: detached construction proof only, not a district scene.
const SOURCE := preload("res://examples/breakwater_r74/n04_va_y04_portals/portal_source.gd")
const SPEC := "res://examples/breakwater_r74/n04_va_y04_portals/portal-verge-trim.json"
var splice_ready := false
var source_rows: Array
var unchanged_faces := 0
var original_road_faces := PackedVector3Array()
var added_faces := PackedVector3Array()
var source_face_by_region: Dictionary = {}
var trimmed: Dictionary

func _ready() -> void:
	super._ready()
	if not approved:
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SPEC))
	if not parsed is Dictionary or parsed.get("scope") != "ISOLATED_NATIVE_PORTALS_NO_GATE_OR_CROSSING_RELEASE":
		push_error("Missing bounded and screened native trim")
		return
	trimmed = parsed
	source_rows = SOURCE.read()
	if source_rows.size() != trimmed.source_face_count or JSON.stringify(source_rows).sha256_text() != trimmed.original_sources_sha256:
		push_error("Current native N04 source differs from the screened original")
		return
	var visuals := {}
	for i: int in source_rows.size():
		var row: Array = source_rows[i]
		var kind: String = row[0]
		var key := str(i)
		var replaces: bool = trimmed.old_verge_replacements.has(key)
		if replaces and kind not in ["RightFootway", "RightFeather"]:
			push_error("Only the original west verge may be trimmed once")
			return
		var output: Array = trimmed.old_verge_replacements[key] if replaces else [row[1]]
		if not replaces:
			unchanged_faces += 1
		var faces: PackedVector3Array = visuals.get(kind,PackedVector3Array())
		for face: Array in output:
			append_face(faces, v3(face[0]), v3(face[1]), v3(face[2]))
			append_face(added_faces, v3(face[0]), v3(face[1]), v3(face[2]))
			if kind == "Carriageway":
				original_road_faces.append_array(PackedVector3Array([v3(face[0]),v3(face[1]),v3(face[2])]))
		visuals[kind] = faces
		source_face_by_region[kind] = int(source_face_by_region.get(kind,0)) + 1
	var shape := paved.get_child(0).shape as ConcavePolygonShape3D
	var all := shape.get_faces()
	all.append_array(added_faces)
	shape.set_faces(all)
	for kind: String in visuals:
		var tint := Color("#444749") if kind == "Carriageway" else Color("#a5a7a0")
		add_visual(visuals[kind],"Retained"+kind,tint)
	splice_ready = true
