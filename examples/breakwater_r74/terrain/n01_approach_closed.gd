extends "res://examples/breakwater_r74/terrain/n01_freight_closed.gd"
## Isolated N01 approach freight section. Both ends remain physically capped.
const APPROACH_SPAN := Vector2(80.5,102.25)

func _closed_span() -> Vector2:
	return APPROACH_SPAN

func _preserved_lamps() -> Array:
	return ["L-N01-03","L-N01-04"]

func _closed_stat_key() -> String:
	return "n01_approach_closed_span_m"

func _closed_paving_prefix(_i:int) -> String:
	return "N01Approach"
