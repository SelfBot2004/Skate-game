extends "res://examples/breakwater_r74/w306_walk/w306_walk.gd"
## Two short original interiors. The bend, N05, PC01 and PC28 remain held.
@export_enum("Diagonal:0","East:1") var section := 0
const UNIT45 := .7071067811865476
const EAST_BASE := 46.390872965260115
const STATIONS := [Vector2(27.75,43.),Vector2(EAST_BASE+.25,EAST_BASE+4.75)]
const START := [Vector2(-305.,-27.5),Vector2(-277.5,0.)]
const OFFSET := [7.5,EAST_BASE]
const HEAD := [Vector2(UNIT45,UNIT45),Vector2.RIGHT]

func _ready() -> void:
	if section in [0,1] and global_transform.is_equal_approx(Transform3D.IDENTITY):
		_fit.call_deferred()

func _fit() -> void:
	var holds := get_node_or_null("../RoadBatchHolds")
	if holds == null:
		return
	for tick in 12:
		await get_tree().physics_frame
		if holds.closed_ready and holds.installed.size()==80:
			await _assemble()
			return

func limits() -> Vector2: return STATIONS[section]
func label() -> String: return "W3-01"
func pavement_name() -> String: return "W301GateCampusPavement%d"%section
func axis(s: float) -> Vector2: return START[section]+HEAD[section]*(s-OFFSET[section])
func station_for_point(p: Vector3) -> float:
	return OFFSET[section]+(Vector2(p.x,p.z)-START[section]).dot(HEAD[section])

func _terminal(_legacy_label: String,_legacy_station: float) -> void:
	var near := caps.is_empty()
	var s := limits().x+.22 if near else limits().y-.22
	super._terminal("W301Section%d%sHold"%[section,"Near" if near else "Far"],s)
	var cap: StaticBody3D=caps[-1]
	var d: Vector2=HEAD[section]
	cap.rotation.y=atan2(d.x,d.y)
	cap.remove_from_group("w306_walk_closed_guard")
	cap.add_to_group("w301_walk_closed_guard")
