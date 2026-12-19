extends "res://examples/breakwater_r74/terrain/n01_freight_closed.gd"
## Another isolated N01 section. The lamp reserve and gap to the first
## section are outside both formation feathers and both physical closures.
const NORTH_SPAN := Vector2(167.75,192.5)

func _closed_span() -> Vector2:
	return NORTH_SPAN

func _preserved_lamps() -> Array:
	return ["L-N01-06","L-N01-07"]

func _closed_stat_key() -> String:
	return "n01_north_closed_span_m"

func _closed_paving_prefix(_i:int) -> String:
	return "N01North"
