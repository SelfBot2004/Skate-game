extends "res://examples/breakwater_r74/terrain/e05_west_recovered.gd"

## One macro terrain and three opt-in closed formations in deterministic order.
func _recovered_road_mask() -> int:
	return RECOVERED_P03 | RECOVERED_E01 | RECOVERED_E05
