extends "res://examples/breakwater_r74/n08_west_shift/n08_continuous_terrain.gd"
## Separate two-cap road approach. No junction or pedestrian crossing is
## emitted. The fixed FL04 and W6-B14 corridor constrain the initial axis.
func _west_offset_at(s:float)->float:
	return super._west_offset_at(s) - .215*(1.-_quintic(s,92.5,101.5)) + .15*_quintic(s,145.,152.)

func _quintic(s:float,a:float,b:float)->float:
	var t:=clampf((s-a)/(b-a),0.,1.)
	return t*t*t*(10.+t*(-15.+6.*t))
