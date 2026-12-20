extends "res://examples/breakwater_r74/w6_b14_pavement/w6_b14_pavement.gd"
## Verified straight interior only. The B22 door, west elbow and J17 stay held.
const X_MIN := 52.5
const X_MAX := 81.
const AT_Z := -2.
const CAP_INSET := .22
var caps: Array[StaticBody3D] = []

func _ready() -> void:
	if global_transform.is_equal_approx(Transform3D.IDENTITY):
		_fit.call_deferred()

func _fit() -> void:
	var holds := get_node_or_null("../RoadBatchHolds")
	if holds == null:
		return
	for tick in 12:
		await get_tree().physics_frame
		if not holds.closed_ready or holds.installed.size() != 80:
			continue
		await _assemble()
		if not installed:
			return
		_add_cap("W6B22WestHold",X_MIN+CAP_INSET)
		_add_cap("W6B22EastHold",X_MAX-CAP_INSET)
		return

func limits() -> Vector2: return Vector2(X_MIN,X_MAX)
func label() -> String: return "W6-B22"
func pavement_name() -> String: return "W6B22QuayFootwaySolid"
func station_for_point(p: Vector3) -> float: return p.x
func axis(x: float) -> Vector2: return Vector2(x,AT_Z)

func _add_cap(title: String, x: float) -> void:
	var cap := StaticBody3D.new()
	cap.name = title
	cap.collision_mask = 0
	cap.add_to_group("w6_b22_walk_closed_guard")
	var size := Vector3(.12,1.14,2.32)
	var panel := BoxShape3D.new()
	panel.size = size
	var collider := CollisionShape3D.new()
	collider.shape = panel
	cap.add_child(collider)
	var board := BoxMesh.new()
	board.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#a77424")
	material.roughness = .84
	board.material = material
	var visual := MeshInstance3D.new()
	visual.mesh = board
	cap.add_child(visual)
	add_child(cap)
	cap.position = Vector3(x,top_y(x,0.)+.52,AT_Z)
	caps.append(cap)
