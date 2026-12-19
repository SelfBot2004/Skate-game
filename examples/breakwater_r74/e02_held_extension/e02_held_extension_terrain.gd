extends "res://examples/breakwater_r74/terrain/e02_wst15_join_trial.gd"
## Extend the north hard cap without altering previously tested paving rows.
const BASE_SPAN := Vector2(52., 145.)
const EXTENDED := Vector2(52., 146.75)

func _e02_prepare() -> bool:
	if e02_spans != [BASE_SPAN] or EXTENDED.y + N02_CAP_M >= 153.68:
		return false
	if not super._e02_prepare():
		return false
	e02_spans = [EXTENDED]
	return true

func _e02_stations(span: Vector2) -> Array[float]:
	var rows: Array[float] = []
	for s: float in super._e02_stations(BASE_SPAN):
		if s <= BASE_SPAN.y:
			rows.append(s)
	for s: float in super._e02_stations(span):
		if s > BASE_SPAN.y + .010:
			rows.append(s)
	return rows
