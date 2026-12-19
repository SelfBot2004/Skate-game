extends "res://examples/breakwater_r74/terrain/closed_perimeter_road_terrain.gd"

var n03_spans: Array[Vector2] = [Vector2(42,107),Vector2(118,132),Vector2(195,247),Vector2(348,384),Vector2(429,496)]
var n03_installed := false

func _ready() -> void:
	super._ready()
	n03_installed = _closed_road_installed
	if n03_installed:
		stats["n03_closed_span_m"] = stats["extra_closed_road_span_m"]

func n03_center_at(s:float)->Vector3:
	return closed_road_center_at(s)

func n03_right_at(s:float)->Vector2:
	return closed_road_right_at(s)

func n03_surface_y(s:float,u:float)->float:
	return closed_road_y_at(s,u)

func _closed_road_configuration()->Dictionary:
	return {
		"id":"N03", "width":7.3, "spans":n03_spans, "length":550.872,
		"prefixes":["N03Arm1","N03Arm2","N03Arm3","N03Arm4","N03Arm5"],
		"junctions":["J04","J08","J09","J10"],
		"crossings":["PC11","PC21","PC22","PC23","PC25","PC27","PC31","PC47"],
		"reservations":["N01","N02","N04","N08","N12","R401","P03","Y06","W3-07",
			"K3-21","K3-22","K3-23","K3-25","K5-12","K5-13","K7-03"],
		"hold_count":12
	}
