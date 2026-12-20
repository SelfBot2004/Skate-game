extends "res://examples/breakwater_r74/w6_b22_walk/w6_b22_walk.gd"
## Two original straight interiors, without the door, elbow or crossing approach.
@export_enum("North:0","Diagonal:1") var section := 0
const LEAD := 1.2165086463351933
const INVSQRT2 := .7071067811865476
const STATIONS := [Vector2(LEAD+9.25,LEAD+27.25),Vector2(LEAD+48.25,LEAD+70.25)]
const ORIGIN := [Vector2(-253.,-70.),Vector2(-253.,-30.)]
const OFFSET := [LEAD,LEAD+40.]
const HEADING := [Vector2(0.,1.),Vector2(-INVSQRT2,INVSQRT2)]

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
			_add_cap("W6B02Section%dNearHold"%section,limits().x+CAP_INSET)
			_add_cap("W6B02Section%dFarHold"%section,limits().y-CAP_INSET)
		return

func limits() -> Vector2: return STATIONS[section]
func label() -> String: return "W6-B02"
func pavement_name() -> String: return "W6B02ApproachPavement%d"%section
func axis(s: float) -> Vector2: return ORIGIN[section]+HEADING[section]*(s-OFFSET[section])
func station_for_point(p: Vector3) -> float:
	return OFFSET[section]+(Vector2(p.x,p.z)-ORIGIN[section]).dot(HEADING[section])

func _add_cap(title: String, s: float) -> void:
	super._add_cap(title,s)
	var cap: StaticBody3D=caps[-1]
	var p := axis(s)
	var d: Vector2=HEADING[section]
	cap.position=Vector3(p.x,top_y(s,0.)+.52,p.y)
	cap.rotation.y=atan2(-d.y,d.x)
	cap.remove_from_group("w6_b22_walk_closed_guard")
	cap.add_to_group("w6_b02_walk_closed_guard")
