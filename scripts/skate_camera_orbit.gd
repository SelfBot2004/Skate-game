extends RefCounted
## Visual-only camera state. Angles and focus move independently of the rider.
const PITCH_MIN := deg_to_rad(-58.0)
const PITCH_MAX := deg_to_rad(66.0)
const PITCH_DEFAULT := deg_to_rad(27.0)
const DRAG_RADIANS := 0.009
const ORBIT_DEFAULT := 4.65
const ORBIT_NEAR := 1.40
const ORBIT_FAR := 8.0
const MIN_PINCH_PIXELS := 24.0
const NO_POINTER := -2
const MOUSE_POINTER := -1
var pointer := NO_POINTER
var second_pointer := NO_POINTER
var first_pos := Vector2.ZERO
var second_pos := Vector2.ZERO
var pinch_span := 0.0
var target_distance := ORBIT_DEFAULT
var draw_distance := ORBIT_DEFAULT
var orbit_yaw := 0.0
var orbit_pitch := PITCH_DEFAULT
var heading_yaw := 0.0
var draw_pitch := PITCH_DEFAULT
var chase_grade_pitch := 0.0
var focus := Vector3.ZERO
var floor_lift := 0.0
var _ground_probe := PhysicsRayQueryParameters3D.new()

func prime(target: Vector3, heading: Vector3, initial_grade := 0.0) -> void:
	focus = target
	floor_lift = 0.0
	heading_yaw = atan2(heading.x, heading.z)
	orbit_yaw = heading_yaw
	draw_pitch = PITCH_DEFAULT
	orbit_pitch = PITCH_DEFAULT
	chase_grade_pitch = asin(clampf(initial_grade,-1.0,1.0))

func recenter(heading: Vector3) -> void:
	release()
	if heading.is_finite() and Vector2(heading.x, heading.z).length_squared() > 0.001:
		var rider_yaw := atan2(heading.x, heading.z)
		# Choose the shortest path around the seam after multi-turn drags.
		orbit_yaw = heading_yaw + angle_difference(heading_yaw, rider_yaw)
	orbit_pitch = PITCH_DEFAULT
	target_distance = ORBIT_DEFAULT

func release() -> void:
	pointer = NO_POINTER
	second_pointer = NO_POINTER
	pinch_span = 0.0

func start_touch(id: int, pos: Vector2) -> bool:
	if id == pointer or id == second_pointer:
		return true
	if pointer == MOUSE_POINTER:
		return false
	if pointer == NO_POINTER:
		pointer = id
		first_pos = pos
		return true
	if second_pointer == NO_POINTER:
		second_pointer = id
		second_pos = pos
		pinch_span = first_pos.distance_to(second_pos)
		return true
	return false

func finish_touch(id: int, canceled: bool) -> bool:
	if id != pointer and id != second_pointer:
		return false
	if canceled or second_pointer == NO_POINTER:
		release()
	else:
		if id == pointer:
			pointer = second_pointer
			first_pos = second_pos
		second_pointer = NO_POINTER
		pinch_span = 0.0
	return true

func move_touch(id: int, pos: Vector2, relative: Vector2) -> bool:
	if id != pointer and id != second_pointer:
		return false
	if id == pointer:
		first_pos = pos
	else:
		second_pos = pos
	if second_pointer == NO_POINTER:
		drag(relative)
	else:
		var span := first_pos.distance_to(second_pos)
		if span >= MIN_PINCH_PIXELS and pinch_span >= MIN_PINCH_PIXELS:
			zoom_by(clampf(pinch_span / span, 0.5, 2.0))
		pinch_span = span
	return true

func zoom_by(multiplier: float) -> void:
	if is_finite(multiplier) and multiplier > 0.0:
		target_distance = clampf(target_distance * multiplier, ORBIT_NEAR, ORBIT_FAR)

func begin(id: int) -> bool:
	if pointer != NO_POINTER:
		return false
	pointer = id
	return true

func drag(displacement: Vector2) -> void:
	orbit_yaw -= displacement.x * DRAG_RADIANS
	# Unwrap the input so a fast drag never causes shortest-path reversal.
	if absf(orbit_yaw) > TAU * 32.0:
		var turns := floorf(orbit_yaw / TAU)
		orbit_yaw -= turns * TAU
		heading_yaw -= turns * TAU
	orbit_pitch = clampf(orbit_pitch + displacement.y * DRAG_RADIANS, PITCH_MIN, PITCH_MAX)

func step(target: Vector3, heading: Vector3, delta: float, orbit: bool) -> Vector3:
	var time := clampf(delta, 0.0, 0.1)
	focus = focus.lerp(target, 1.0 - exp(-20.0 * time))
	var yaw := orbit_yaw if orbit else atan2(heading.x, heading.z)
	var yaw_weight := 1.0 - exp(-(19.0 if orbit else 11.0) * time)
	heading_yaw = lerpf(heading_yaw, yaw, yaw_weight) if orbit else lerp_angle(heading_yaw, yaw, yaw_weight)
	draw_pitch = lerpf(draw_pitch, orbit_pitch, 1.0 - exp(-19.0 * time))
	var horizontal := Vector3(sin(heading_yaw), 0.0, cos(heading_yaw))
	if orbit:
		draw_distance = lerpf(draw_distance, target_distance, 1.0 - exp(-12.0 * time))
		return horizontal * cos(draw_pitch) - Vector3.UP * sin(draw_pitch)
	# Grade changes abruptly at contact; ease only the visual boom, never
	# the rider's floor normal, and let clearance still act immediately.
	var pitch := atan2(heading.y,Vector2(heading.x,heading.z).length())
	chase_grade_pitch = lerpf(chase_grade_pitch,pitch,1.0-exp(-10.0*time))
	return horizontal*cos(chase_grade_pitch) + Vector3.UP*sin(chase_grade_pitch)

func chase_aim_heading() -> Vector3:
	return Vector3(sin(heading_yaw),0.0,cos(heading_yaw))


func slide_above_ground(space: PhysicsDirectSpaceState3D, eye: Vector3, excluded: RID, mask: int, delta: float, near_m: float) -> Vector3:
	if space == null:
		return eye
	var radius := maxf(0.27, near_m * 1.6)
	var needed := 0.0
	# Skip high-angle orbits. Start below head height so an overhead deck
	# is handled by the wall/ceiling sweep instead of becoming the floor.
	if eye.y < focus.y + radius + 0.50:
		_ground_probe.from = Vector3(eye.x, focus.y + radius + 0.40, eye.z)
		_ground_probe.to = Vector3(eye.x, eye.y - radius - 0.25, eye.z)
		_ground_probe.exclude = [excluded]
		_ground_probe.collision_mask = mask
		if _ground_probe.from.y > _ground_probe.to.y:
			var hit := space.intersect_ray(_ground_probe)
			if not hit.is_empty():
				var normal: Vector3 = hit.normal
				var contact: Vector3 = hit.position
				if normal.y > 0.50:
					var gap := contact.y + (radius + 0.09) / normal.y - eye.y
					# Rounded approach to contact; glide rather than bounce.
					const KNEE := 0.13
					needed = maxf(0.0, gap)
					if absf(gap) < KNEE:
						needed = (gap + KNEE) * (gap + KNEE) / (4.0 * KNEE)
	floor_lift = maxf(needed, lerpf(floor_lift, needed, 1.0 - exp(-17.0 * clampf(delta, 0.0, 0.1))))
	return eye + Vector3.UP * floor_lift
