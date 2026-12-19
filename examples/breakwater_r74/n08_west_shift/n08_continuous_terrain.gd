extends "res://examples/breakwater_r74/n08_west_shift/n08_west_shift_terrain.gd"

## Zero shift, slope and added curvature at s104; constant 0.74 m by s119.
## No move to a native junction/crossing or an existing published scene.
func _west_offset_at(s:float)->float:
	var t:=clampf((s-104.)/15.,0.,1.)
	return WEST_M*t*t*t*(10.+t*(-15.+6.*t))
