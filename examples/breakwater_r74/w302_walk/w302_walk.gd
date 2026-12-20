extends "res://examples/breakwater_r74/w306_walk/w306_walk.gd"
## Two bounded pieces of the campus / welfare walk; no duplicate K3-02 mesh.
@export_enum("West:0","East:1") var section: int = 0
const X_SPANS := [Vector2(-183.,-176.),Vector2(-168.5,-157.5)]
const PATH_Z := 25.

func _ready() -> void:
	if section not in [0,1] or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	_fit_closed_host.call_deferred()

func _fit_closed_host() -> void:
	var holds := get_node_or_null("../RoadBatchHolds")
	if holds == null:
		return
	for tick in 12:
		await get_tree().physics_frame
		if holds.closed_ready and holds.installed.size()==80:
			await _assemble()
			return

func limits() -> Vector2: return X_SPANS[section]
func label() -> String: return "W3-02"
func pavement_name() -> String: return "W302CampusWelfareWalk%d" % section
func axis(s: float) -> Vector2: return Vector2(s, PATH_Z)
func station_for_point(p: Vector3) -> float: return p.x

func _terminal(_legacy_label: String, _legacy_station: float) -> void:
	var near := caps.is_empty()
	var s := limits().x+.22 if near else limits().y-.22
	super._terminal("W302Section%d%sHold" % [section,"Near" if near else "Far"],s)
	var cap := caps[-1]
	cap.rotation.y = PI*.5
	cap.remove_from_group("w306_walk_closed_guard")
	cap.add_to_group("w302_walk_closed_guard")
