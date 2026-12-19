extends "res://examples/breakwater_r74/terrain/e02_closed_road_terrain.gd"
## Private opt-in axis trial. Holds, WST15, and original two-span scene stay untouched.
## Quintic fits tie to the survey position, first and second derivative at s59/119.
const LO := 59.
const HI := 119.
const X := [36.274552,-17.3992638,83.2896000054,-50.0363076233,-4.2019421696,9.2563775875]
const Z := [24.012512,57.0698832,7.3296000028,-39.0008608012,43.4906783941,-15.1803887957]

func _ready() -> void:
	e02_spans = [Vector2(52.,145.)]
	super._ready()

func _e02_prefixes() -> Array:
	return ["E02WstJoin"]

func _e02_trial_single() -> bool:
	return true

func e02_center_at(s:float) -> Vector3:
	var base := super.e02_center_at(s)
	if s<=LO or s>=HI:
		return base
	var t := (s-LO)/(HI-LO)
	# Horizontal shift only. All original longitudinal grade pins survive.
	var bump := 3.*pow(4.*t*(1.-t),3.)*(1.-.5*(2.*t-1.))
	return Vector3(_poly(X,t)+bump,base.y,_poly(Z,t))

func _poly(values:Array,t:float) -> float:
	var y := 0.
	for i in range(values.size()-1,-1,-1):
		y = y*t+float(values[i])
	return y

func _e02_stations(span:Vector2) -> Array[float]:
	# The unchanged, non-linear outer runouts need denser tessellation
	# in this scene, rather than relaxing the native height screen.
	var rows := super._e02_stations(span)
	for i in range(1,20):
		for s:float in [span.x-N02_CAP_M+.0625*i,span.y+N02_CAP_M-.0625*i]:
			var clear := true
			for q:float in rows:
				if absf(s-q)<.010:
					clear=false
					break
			if clear:rows.append(s)
	rows.sort()
	return rows
