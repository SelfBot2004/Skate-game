extends "res://examples/breakwater_r74/terrain/r401_north_closed.gd"
## Closed test only: bridge 3 m between prior 12.5 m and 47.5 m witnesses.
## Do not open J23, J25, W402 or rely on the taper for pedestrian access.
const JOIN := Vector2(255.75,318.75)

func _closed_span() -> Vector2:
	return JOIN

func _closed_stat_key() -> String:
	return "r401_w402_join_trial_m"

func _closed_paving_prefix(_i:int) -> String:
	return "R401W402Join"

func _closed_pave_half_at(s:float,side:float) -> float:
	return _closed_pave_half() if side>=0. else lerpf(3.99,_closed_pave_half(),smoothstep(268.25,271.25,s))

func _closed_cut_half_at(s:float,side:float) -> float:
	return _closed_cut_half() if side>=0. else lerpf(4.48,_closed_cut_half(),smoothstep(268.25,271.25,s))
