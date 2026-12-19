extends "res://examples/breakwater_r74/terrain/e03_west_closed.gd"
## Independent rail-side carriageway between J19 and the PC33 reserve.
func _closed_span() -> Vector2:
	return Vector2(89.5,123.25)

func _closed_paths() -> Array:
	return ["K3-10","K3-08","W3-09","E05"]

func _e03_span_stat() -> String:
	return "e03_mid_closed_span_m"
