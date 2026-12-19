extends "res://examples/breakwater_r74/terrain/r401_long_closed.gd"
## Independent western industrial spine preview north of the central holds.
const NORTH_SPAN := Vector2(271.25,318.75)

func _closed_span() -> Vector2:
	return NORTH_SPAN

func _closed_path_guards() -> Array:
	return ["W402","W404","K5-03","K5-02"]

func _closed_stat_key() -> String:
	return "r401_north_closed_span_m"
