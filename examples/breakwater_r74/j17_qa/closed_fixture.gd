extends Node3D
## Standalone QA pad: shared surface, three temporary caps, no route ownership.

const RECORD := "res://examples/breakwater_r74/j17_qa/formation.json"
const CAP_DEPTH := 0.12
const CAP_HEIGHT := 1.4
var record: Dictionary
var outline := PackedVector2Array()
var triangles := PackedInt32Array()
var road: StaticBody3D
var caps: Dictionary = {}


func height_at(xz: Vector2) -> float:
	var o: Array = record.origin_xzy_m
	var g: Array = record.gradient_xz
	return o[2] + (xz.x - o[0]) * g[0] + (xz.y - o[1]) * g[1]


func _ready() -> void:
	record = JSON.parse_string(FileAccess.get_file_as_string(RECORD))
	if record.get("status") != "QA_ONLY_CLOSED":
		push_error("J17 fixture must declare its hold")
		return
	for p: Array in record.outline_xz:
		outline.append(Vector2(p[0], p[1]))
	triangles = Geometry2D.triangulate_polygon(outline)
	if triangles.size() != (outline.size() - 2) * 3:
		push_error("J17 outline did not fully triangulate")
		return
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, triangles.size(), 3):
		var a := outline[triangles[i]]
		var b := outline[triangles[i + 1]]
		var c := outline[triangles[i + 2]]
		# Godot uses clockwise order for front faces. An X/Z CCW
		# list maps to the required upper face in this basis.
		if (b - a).cross(c - a) < 0.0:
			var swap := b
			b = c
			c = swap
		for p: Vector2 in [a, b, c]:
			mesh.set_uv(p / 4.0)
			mesh.add_vertex(Vector3(p.x, height_at(p), p.y))
	mesh.generate_normals()
	var model := mesh.commit()
	road = StaticBody3D.new()
	road.name = "J17GradeOnlySurface"
	add_child(road)
	var shape := CollisionShape3D.new()
	shape.shape = model.create_trimesh_shape()
	road.add_child(shape)
	var visual := MeshInstance3D.new()
	visual.mesh = model
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.19, 0.20, 0.21)
	asphalt.roughness = 0.94
	visual.material_override = asphalt
	road.add_child(visual)
	for label: String in record.portals:
		var portal: Dictionary = record.portals[label]
		var p := Vector2(portal.xz[0], portal.xz[1])
		var d := Vector2(portal.inward_xz[0], portal.inward_xz[1])
		var cap := StaticBody3D.new()
		cap.name = "QA_" + label + "_Hold"
		var outer := p - d * CAP_DEPTH * 0.5
		cap.position = Vector3(outer.x, portal.datum_y_m + CAP_HEIGHT * 0.5 - 0.07, outer.y)
		cap.rotation.y = atan2(d.x, d.y)
		var size := Vector3(portal.half_width_m * 2.0, CAP_HEIGHT, CAP_DEPTH)
		var block := BoxShape3D.new()
		block.size = size
		var collision := CollisionShape3D.new()
		collision.shape = block
		cap.add_child(collision)
		var barrier_mesh := BoxMesh.new()
		barrier_mesh.size = size
		var panel := MeshInstance3D.new()
		panel.mesh = barrier_mesh
		var hazard := StandardMaterial3D.new()
		hazard.albedo_color = Color(0.94, 0.43, 0.08)
		panel.material_override = hazard
		cap.add_child(panel)
		add_child(cap)
		caps[label] = cap
