extends RefCounted
## Render-only load cues. This state must never affect collision or trick credit.
const MAX_CARVE := 0.074 # ~4.2°, visibly shifts the loaded side without a cartoon tip.
const MAX_CATCH := 0.070 # ~4°, biased toward the first distinct shoe approach.
var roll := 0.0
var pitch := 0.0
var first_end := 0
var _window := 0.0
var _consumed_catch := false

func reset() -> void:
	roll = 0.0
	pitch = 0.0
	first_end = 0
	_window = 0.0
	_consumed_catch = false

func ground_cue(steer: float, rolling_speed: float, allowed: bool, delta: float) -> void:
	var target := clampf(steer,-1.0,1.0) * smoothstep(0.6,7.0,rolling_speed) * MAX_CARVE if allowed else 0.0
	roll = lerpf(roll,target,1.0-exp(-(12.0 if allowed else 21.0)*delta))
	if absf(roll)<0.0001: roll = 0.0

func catch_cue(front: Vector2, rear: Vector2, sampling: bool, on_ground: bool, delta: float) -> void:
	# Each sample is [signed gap to grip before IK correction, end Z].
	# A face-up, late-flight caller is the only source of a new catch.
	if sampling and not _consumed_catch:
		var a := front.x >= -0.020 and front.x <= 0.025
		var b := rear.x >= -0.020 and rear.x <= 0.025
		if a != b:
			var other_gap := rear.x if a else front.x
			var end := front.y if a else rear.y
			if other_gap > 0.032 and absf(end)>0.035:
				_consumed_catch = true
				first_end = 1 if end>0.0 else -1
				_window = 0.085
	_window = maxf(0.0,_window-delta)
	var target := float(first_end)*MAX_CATCH if _window>0.0 else 0.0
	pitch = move_toward(pitch,target,delta*(1.65 if _window>0.0 else 0.69))
	if on_ground and _window<=0.0:
		_consumed_catch = false
		first_end = 0

func correction(grounded: bool) -> Transform3D:
	var rotation := Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,pitch)
	var pivot := Vector3(-signf(roll)*0.105,-0.10,signf(pitch)*0.30) if grounded else Vector3.ZERO
	return Transform3D(rotation,pivot-rotation*pivot)
