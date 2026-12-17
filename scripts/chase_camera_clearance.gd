extends RefCounted
## Constrain the camera only; never feed its motion back into rider physics.
const RELEASE_RATE := 5.0
const CONTACT_PAD_M := 0.06
const MIN_CHASE_BOOM_M := 0.85
var _cutback_m := 0.0
var _shape := SphereShape3D.new()
var _query := PhysicsShapeQueryParameters3D.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _escape_side := 0
var _blending_escape := false
var _previous_offset := Vector3.ZERO
var _previous_valid := false

func _init() -> void:
	_shape.radius = 0.27
	_query.shape = _shape
	_query.collide_with_areas = false
	_query.collide_with_bodies = true

func reset() -> void:
	_cutback_m = 0.0
	_escape_side = 0
	_blending_escape = false
	_previous_valid = false

func _free(space: PhysicsDirectSpaceState3D, point: Vector3) -> bool:
	_query.transform = Transform3D(Basis.IDENTITY,point)
	_query.motion = Vector3.ZERO
	return space.intersect_shape(_query,1).is_empty()

func _line_clear(space: PhysicsDirectSpaceState3D, origin: Vector3, eye: Vector3) -> bool:
	if origin.distance_squared_to(eye)<0.00001: return true
	_ray.from=origin
	_ray.to=eye
	return space.intersect_ray(_ray).is_empty()

func _safe_length(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> float:
	_query.transform = Transform3D(Basis.IDENTITY,from)
	_query.motion = to-from
	var length := _query.motion.length()
	if length<.001: return 0.0
	var fractions := space.cast_motion(_query)
	return maxf(0.0,fractions[0]*length-CONTACT_PAD_M) if fractions.size()==2 and fractions[0]<1.0 else length

func _safe_origin(space: PhysicsDirectSpaceState3D, anchor: Vector3, slide: Vector3) -> Vector3:
	if _free(space,anchor): return anchor
	# A cast from an already overlapping sphere is not dependable. Search a
	# short way out on the rider's side, without moving the collision body.
	var info := space.get_rest_info(_query)
	var away: Vector3 = info.get("normal",Vector3.ZERO)
	for v: Vector3 in [away*.16,away*.32,away*.48,Vector3.UP*.30,Vector3.DOWN*.30,slide*.38,-slide*.38,
		(slide+Vector3.UP)*.30,(-slide+Vector3.UP)*.30]:
		var p := anchor+v
		if _free(space,p) and _line_clear(space,anchor,p):
			return p
	return Vector3.INF

func _visible_eye(space: PhysicsDirectSpaceState3D, anchor: Vector3, eye: Vector3) -> bool:
	return _free(space,eye) and _line_clear(space,anchor,eye)

func _escape_eye(space: PhysicsDirectSpaceState3D, anchor: Vector3, start: Vector3, behind: Vector3, side: Vector3) -> Vector3:
	var preferred := _escape_side if _escape_side!=0 else 1
	# A close wall can leave no room directly behind the rider. Try a
	# stable raised side view, then a higher perch, all on the visible side.
	for sign_side: int in [preferred,-preferred,0,2]:
		var offset: Vector3
		match sign_side:
			0: offset=Vector3.UP*1.55-behind*.42
			2: offset=Vector3.UP*.42-behind*1.25 # low roof and both sides blocked
			_: offset=side*float(sign_side)*1.18+Vector3.UP*.62-behind*.35
		var p := anchor+offset
		if _visible_eye(space,anchor,p) and _safe_length(space,start,p)>=start.distance_to(p)-.002:
			_escape_side=0 if sign_side==2 else sign_side
			return p
	return Vector3.INF

func resolve(space: PhysicsDirectSpaceState3D, anchor: Vector3, eye: Vector3, excluded: RID, mask: int, delta: float, near_m := 0.05, allow_escape := true) -> Vector3:
	if space == null or eye.distance_squared_to(anchor)<.000001: return eye
	var dt := clampf(delta,0.0,0.1)
	var radius := maxf(.27,near_m*1.6)
	if not is_equal_approx(_shape.radius,radius): _shape.radius=radius
	_query.exclude=[excluded]
	_query.collision_mask=mask
	_ray.exclude=_query.exclude
	_ray.collision_mask=mask
	var behind := (eye-anchor).slide(Vector3.UP).normalized()
	if behind.is_zero_approx(): behind=Vector3.FORWARD
	var side := behind.cross(Vector3.UP)
	var start := _safe_origin(space,anchor,side)
	if not start.is_finite():
		# A genuinely cramped pocket may fit the near plane but not the
		# standard protection sphere; keep a conservative minimum radius.
		_shape.radius=maxf(.10,near_m*1.8)
		start=_safe_origin(space,anchor,side)
	if not start.is_finite():
		var last := anchor+_previous_offset
		if _previous_valid and _visible_eye(space,anchor,last): return last
		return anchor
	var distance := start.distance_to(eye)
	if distance<.001: return start
	var safe_m := _safe_length(space,start,eye)
	var required := distance-safe_m
	_cutback_m=maxf(required,_cutback_m*exp(-RELEASE_RATE*dt))
	var primary := start.lerp(eye,1.0-clampf(_cutback_m/distance,0.0,1.0))
	var shifted := start.distance_squared_to(anchor)>.000001
	var primary_visible := not shifted or _line_clear(space,anchor,primary)
	var use_escape := allow_escape and (not primary_visible or primary.distance_to(anchor)<(1.10 if _blending_escape else MIN_CHASE_BOOM_M))
	var target := primary if primary_visible else start
	var found_escape := false
	if use_escape:
		var alternate := _escape_eye(space,anchor,start,behind,side)
		if alternate.is_finite():
			target=alternate
			found_escape=true
	if found_escape or _blending_escape:
		var from := anchor+_previous_offset
		if _previous_valid and _visible_eye(space,anchor,from):
			var blend := from.lerp(target,1.0-exp(-10.0*dt))
			if _visible_eye(space,anchor,blend) and _safe_length(space,from,blend)>=from.distance_to(blend)-.002:
				target=blend
		_blending_escape=found_escape or target.distance_to(primary)>.018
		if not _blending_escape: _escape_side=0
	_previous_offset=target-anchor
	_previous_valid=true
	return target
