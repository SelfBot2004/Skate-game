extends "res://examples/breakwater_r74/terrain/n01_freight_closed.gd"
## Closed four-span assembly. Three temporary shoulder windows avoid fixed
## lamps. They are not sidewalk links; the full 7.3 m asphalt is continuous.
const JOIN_SPAN := Vector2(80.5,192.5)
const JOIN_LAMPS := ["L-N01-03","L-N01-04","L-N01-05","L-N01-06","L-N01-07"]
const EAST_STATIONS := [105.0,164.8]
const WEST_STATIONS := [132.4]
const SHOULDER_LIMIT := 4.02

func _closed_span() -> Vector2:
	return JOIN_SPAN

func _preserved_lamps() -> Array:
	return JOIN_LAMPS

func _closed_stat_key() -> String:
	return "n01_trial_continuous_carriageway_m"

func _closed_paving_prefix(_i:int) -> String:
	return "N01JoinTrial"

func _closed_pave_half_at(s:float,side:float) -> float:
	var pinch := 0.
	for lamp:float in (EAST_STATIONS if side<0. else WEST_STATIONS):
		pinch = maxf(pinch,smoothstep(lamp-7.,lamp-2.25,s)*(1.-smoothstep(lamp+2.25,lamp+7.,s)))
	return lerpf(_closed_pave_half(),SHOULDER_LIMIT,pinch)

func _closed_cut_half_at(s:float,side:float) -> float:
	return _closed_pave_half_at(s,side)+(_closed_cut_half()-_closed_pave_half())
