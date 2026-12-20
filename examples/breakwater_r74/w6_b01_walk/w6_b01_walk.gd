extends "res://examples/breakwater_r74/w6_b22_walk/w6_b22_walk.gd"
## Two surveyed gatehouse interiors. The doorway, staff gate and J01 stay held.
@export_enum("North:0","South:1") var section := 0
const STATIONS := [Vector2(-69.75,-61.5),Vector2(-58.5,-50.5)]
const HEAD := Vector2.DOWN
const X_LINE := -327.

func _fit() -> void:
	if section not in [0,1]:
		return
	var holds := get_node_or_null("../RoadBatchHolds")
	if holds == null:
		return
	for tick in 12:
		await get_tree().physics_frame
		if not holds.closed_ready or holds.installed.size()!=80:
			continue
		await _assemble()
		if installed:
			_add_cap("W6B01Section%dNearHold"%section,limits().x+CAP_INSET)
			_add_cap("W6B01Section%dFarHold"%section,limits().y-CAP_INSET)
		return

func limits() -> Vector2: return STATIONS[section]
func label() -> String: return "W6-B01"
func pavement_name() -> String: return "W6B01ApproachPavement%d"%section
func axis(s: float) -> Vector2: return Vector2(X_LINE,s)
func station_for_point(p: Vector3) -> float:
	return p.z

func _add_cap(title: String, s: float) -> void:
	super._add_cap(title,s)
	var cap: StaticBody3D=caps[-1]
	var p := axis(s)
	var d := HEAD
	cap.position=Vector3(p.x,top_y(s,0.)+.52,p.y)
	cap.rotation.y=atan2(-d.y,d.x)
	cap.remove_from_group("w6_b22_walk_closed_guard")
	cap.add_to_group("w6_b01_walk_closed_guard")
