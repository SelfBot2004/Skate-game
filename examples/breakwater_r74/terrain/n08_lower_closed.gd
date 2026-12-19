extends "res://examples/breakwater_r74/terrain/n08_south_closed.gd"
## Standalone lower-chainage N08 fixture; both physical terminals remain capped.
const LOWER_SPAN := Vector2(17.75,42.25)

var n08_lower_spans: Array[Vector2] = [LOWER_SPAN]
var n08_lower_installed := false

func _ready() -> void:
	n08_south_spans = n08_lower_spans.duplicate()
	super._ready()
	n08_lower_installed = n08_south_installed

func _n08_span() -> Vector2:
	return LOWER_SPAN

func _n08_lamps() -> Array:
	return ["L-N08-01","L-N08-02"]

func _e05_paving_prefix() -> String:
	return "N08Lower"

func _e05_span_stat() -> String:
	return "n08_lower_closed_span_m"

func n08_lower_center_at(s:float) -> Vector3:
	return n08_south_center_at(s)

func n08_lower_right_at(s:float) -> Vector2:
	return n08_south_right_at(s)

func n08_lower_surface_y(s:float,u:float) -> float:
	return n08_south_surface_y(s,u)
