extends "res://examples/breakwater_r74/terrain/n01_freight_closed.gd"
## Isolated N01 south freight section. Both ends remain physically capped.
const SOUTH_SPAN := Vector2(107.5,129.25)

func _closed_span() -> Vector2:
	return SOUTH_SPAN

func _preserved_lamps() -> Array:
	return ["L-N01-04","L-N01-05"]

func _closed_stat_key() -> String:
	return "n01_south_closed_span_m"

func _closed_paving_prefix(_i:int) -> String:
	return "N01South"
