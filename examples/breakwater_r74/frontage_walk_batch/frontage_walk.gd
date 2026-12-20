extends "res://examples/breakwater_r74/w6_b14_pavement/w6_b14_pavement.gd"
## Held survey interior only. No connection at either end.
@export var survey_id: String
@export var start_m: float
@export var end_m: float
@export var origin: Vector2
@export var heading: Vector2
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
		_add_cap("NearHold",start_m+CAP_INSET)
		_add_cap("FarHold",end_m-CAP_INSET)
		return

func limits() -> Vector2: return Vector2(start_m,end_m)
func label() -> String: return survey_id
func pavement_name() -> String: return survey_id.replace("-", "")+"FootwaySolid"
func station_for_point(p: Vector3) -> float: return start_m + (Vector2(p.x,p.z)-origin).dot(heading)
func walk_half_width() -> float: return 1.0
func axis(x: float) -> Vector2: return origin+heading*(x-start_m)

func _add_cap(title: String, x: float) -> void:
	var cap := StaticBody3D.new()
	cap.name = title
	cap.collision_mask = 0
	cap.add_to_group("frontage_walk_closed_guard")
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
	var p := axis(x)
	cap.position = Vector3(p.x,top_y(x,0.)+.52,p.y)
	cap.rotation.y = atan2(-heading.y,heading.x)
	caps.append(cap)
