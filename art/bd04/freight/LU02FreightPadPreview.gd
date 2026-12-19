extends Node3D
## Standalone coordination preview: local y=0 is the walkable finished floor.
## Never place as a production prefab; this scene has no verified exterior approach.

const Dressing = preload("res://art/bd04/freight/FreightYardDressing.tscn")
const HEIGHT := 2.7
const GATE_CENTRE_Z := 2.2
const GATE_WIDTH := 1.35

func _ready() -> void:
	add_child(Dressing.instantiate())
	var paving := paint(Color(0.25, 0.25, 0.24))
	var metal := paint(Color(0.25, 0.33, 0.31))
	var steel := paint(Color(0.39, 0.45, 0.42))
	panel("PreviewFloor", Vector3(0,-0.10,0), Vector3(14,0.20,10), paving)
	# Separate closed staff-only gate on the east side. No public interaction.
	run_fence("NorthFence", Vector3(0,0,-4.94), 13.88, false, metal)
	run_fence("SouthFence", Vector3(0,0,4.94), 13.88, false, metal)
	run_fence("WestFence", Vector3(-6.94,0,0), 10, true, metal)
	run_fence("EastNorthFence", Vector3(6.94,0,-1.7375), 6.525, true, metal)
	run_fence("EastSouthFence", Vector3(6.94,0,3.9375), 2.125, true, metal)
	run_fence("StaffGateLocked", Vector3(6.94,0,GATE_CENTRE_Z), GATE_WIDTH, true, steel)
	var marker := Marker3D.new()
	marker.name = "StaffGateInterior"
	marker.position = Vector3(5.65,0,GATE_CENTRE_Z)
	add_child(marker)
	var exterior := Marker3D.new()
	exterior.name = "StaffGateExternalTieInUnverified"
	exterior.position = Vector3(7.1,0,GATE_CENTRE_Z)
	add_child(exterior)
	var label := Label3D.new()
	label.position = Vector3(7,1.75,GATE_CENTRE_Z)
	label.rotation_degrees.y = 90
	label.text = "STAFF ONLY\nKEEP GATE SHUT"
	label.font_size = 24
	label.pixel_size = 0.006
	label.double_sided = false
	add_child(label)

func paint(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.87
	return m

func mesh_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)

func panel(label: String, pos: Vector3, size: Vector3, mat: Material = null) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	add_child(body)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	if mat:
		mesh_box(body, Vector3.ZERO, size, mat)
	return body

func run_fence(label: String, pos: Vector3, span: float, east_west_normal: bool, mat: Material) -> void:
	var body := panel(label, pos + Vector3.UP * (HEIGHT / 2.0), Vector3(span, HEIGHT, 0.12))
	if east_west_normal:
		body.rotation_degrees.y = 90
	for offset_y in [-1.15, 0.0, 1.32]:
		mesh_box(body, Vector3(0,offset_y,0), Vector3(span,0.06,0.08), mat)
	var posts := ceili(span/0.22)
	for i in range(posts+1):
		mesh_box(body, Vector3(-span/2.0+span*i/posts,0,0), Vector3(0.035,HEIGHT,0.065),mat)
