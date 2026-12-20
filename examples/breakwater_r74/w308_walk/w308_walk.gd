extends "res://examples/breakwater_r74/k324_walk/k324_walk.gd"
## Two disjoint held survey intervals.
@export var diagonal: bool = false
const STRAIGHT := Vector2(39.87570384968221,45.87570384968221)
const DIAGONAL := Vector2(46.87570384968221,55.62570384968221)
const STRAIGHT_ORIGIN := Vector2(-95.,-14.25)
const DIAGONAL_ORIGIN := Vector2(-94.88819660112502,-7.276393202250021)
const STRAIGHT_HEADING := Vector2(0.,1.)
const DIAGONAL_HEADING := Vector2(.4472135955,.894427191)

func _fit() -> void:
	var holds := get_node_or_null("../RoadBatchHolds")
	if holds == null: return
	for tick in 12:
		await get_tree().physics_frame
		if not holds.closed_ready or holds.installed.size() != 80: continue
		await _assemble()
		if not installed: return
		_add_cap("W308NearHold",limits().x+CAP_INSET)
		_add_cap("W308FarHold",limits().y-CAP_INSET)
		return

func limits() -> Vector2: return DIAGONAL if diagonal else STRAIGHT
func heading() -> Vector2: return DIAGONAL_HEADING if diagonal else STRAIGHT_HEADING
func label() -> String: return "W3-08"
func pavement_name() -> String: return "W308FootwaySolid"
func station_for_point(p: Vector3) -> float: return limits().x+(Vector2(p.x,p.z)-axis(limits().x)).dot(heading())
func walk_half_width() -> float: return 1.25
func axis(s: float) -> Vector2:
	return (DIAGONAL_ORIGIN if diagonal else STRAIGHT_ORIGIN)+heading()*(s-limits().x)

func _add_cap(title: String, x: float) -> void:
	var cap := StaticBody3D.new()
	cap.name = title
	cap.collision_mask = 0
	cap.add_to_group("w308_walk_closed_guard")
	var size := Vector3(.12,1.14,2.82)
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
	cap.rotation.y = atan2(-heading().y,heading().x)
	caps.append(cap)
