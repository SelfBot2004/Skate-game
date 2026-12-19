class_name SkateRider
extends CharacterBody3D

const G := 9.81
const PUSH_ACCEL := 4.0
const ROLL_DRAG := 0.12
const MAX_SPEED := 75.0
const StreetBoard = preload("res://scripts/street_board_visual.gd")
const BoardLoad = preload("res://scripts/board_load_pose.gd")
const TrellisVisual = preload("res://scripts/trellis_rider_visual.gd")
var _board_render: Node3D
var _prototype_visual: Node3D
var _trellis_visual: Node3D
var skater_preset := 0
var _steer_at_speed := 0.0
var _load := BoardLoad.new()
var _board_frame := Basis.IDENTITY
var throttle: float = 0.0
var steer: float = 0.0
var jump_requested := false
var heading := Vector3.FORWARD * -1.0
var board_visual: Node3D
var grounded_last := false
var peak_speed := 0.0
var airtime := 0.0
var last_airtime := 0.0
var max_airtime := 0.0
var last_impact_speed := 0.0
var last_landing_quality: StringName = &""
var max_impact_speed := 0.0
var landings := 0
var spawn_grace := 0.0
# Closed street QA may explicitly nominate one continuous, shallow surface.
# Default null: normal SkateRider floor behavior remains untouched.
var rolling_contact_surface: StaticBody3D
const ROLLING_CONTACT_GAP := 0.003


func _ready() -> void:
	floor_max_angle = deg_to_rad(78.0)
	floor_snap_length = 0.35
	floor_stop_on_slope = false
	floor_constant_speed = false
	var hitbox := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.24
	capsule.height = 0.6
	hitbox.shape = capsule
	add_child(hitbox)
	board_visual = Node3D.new()
	add_child(board_visual)
	var detail := StreetBoard.new()
	detail.position.y=-0.20
	board_visual.add_child(detail)
	if detail.configure():
		_board_render=detail
	else:
		detail.queue_free()
		_mesh_box(Vector3(0.28, 0.075, 0.85), Vector3(0,-0.20,0), Color("2d4e69"))
		for x in [-0.13,0.13]:
			for z in [-0.29,0.29]:
				_mesh_box(Vector3(.08,.12,.12),Vector3(x,-.26,z),Color("292e31"))
	_prototype_visual = Node3D.new()
	board_visual.add_child(_prototype_visual)
	_mesh_box(Vector3(0.32, 0.55, 0.22), Vector3(0, 0.72, 0), Color("e28941"), _prototype_visual)
	_mesh_box(Vector3(0.22, 0.24, 0.22), Vector3(0, 1.12, 0), Color("ddba92"), _prototype_visual)
	for x in [-0.10, 0.10]:
		_mesh_box(Vector3(0.13, 0.65, 0.14), Vector3(x, 0.16, 0), Color("394c65"), _prototype_visual)

func set_skater_preset(preset: int) -> void:
	preset = clampi(preset, 0, TrellisVisual.ASSETS.size() - 1)
	if preset == skater_preset:
		return
	if is_instance_valid(_trellis_visual):
		board_visual.remove_child(_trellis_visual)
		_trellis_visual.queue_free()
		_trellis_visual = null
	skater_preset = 0
	_prototype_visual.show()
	if preset > 0:
		var visual := TrellisVisual.new()
		if visual.configure(preset):
			board_visual.add_child(visual)
			visual.reset_pose()
			_trellis_visual = visual
			skater_preset = preset
			_prototype_visual.hide()
		else:
			visual.free()

func _mesh_box(size: Vector3, pos: Vector3, color: Color, parent: Node3D = null) -> void:
	var instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	instance.mesh = box
	instance.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	instance.material_override = mat
	(board_visual if parent == null else parent).add_child(instance)

func reset_at(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3(0, 0, 3.0)
	heading = Vector3(0, 0, 1)
	grounded_last = false
	peak_speed = 0.0
	airtime = 0.0
	last_airtime = 0.0
	max_airtime = 0.0
	last_impact_speed = 0.0
	last_landing_quality = &""
	max_impact_speed = 0.0
	landings = 0
	spawn_grace = 0.3
	jump_requested = false
	_steer_at_speed = 0.0
	_load.reset()
	_board_frame = Basis.IDENTITY
	board_visual.transform = Transform3D.IDENTITY
	if is_instance_valid(_trellis_visual):
		_trellis_visual.reset_pose()
	if is_instance_valid(_board_render):
		_board_render.reset_wheels()

# Ease small high-speed corrections while leaving the full steady turn
# and the old low-speed response available to the player.
func _rolling_steer(input: float, speed: float, delta: float) -> float:
	var mix := smoothstep(15.0,26.0,speed)
	if mix==0.0:
		_steer_at_speed=input
		return input
	var target := lerpf(input,input*(.52+.48*absf(input)),mix)
	var releasing := is_zero_approx(input) or signf(target)!=signf(_steer_at_speed)
	var rate := lerpf(88.0,27.0 if releasing else 19.0,mix)
	_steer_at_speed=lerpf(_steer_at_speed,target,1.0-exp(-rate*delta))
	return _steer_at_speed

# Measure yaw across the actual landing plane. The board can land fakie
# (either end forward); near-stationary drops have no meaningful yaw.
static func landing_drift_degrees(incoming: Vector3, board_heading: Vector3, normal: Vector3) -> float:
	var travel := incoming.slide(normal)
	var board_axis := board_heading.slide(normal)
	if travel.length_squared() < 0.25 or board_axis.is_zero_approx():
		return 0.0
	var aligned := absf(travel.normalized().dot(board_axis.normalized()))
	return rad_to_deg(acos(clampf(aligned, 0.0, 1.0)))

# Feedback only: big stunts can land hard without an automatic bail.
static func landing_quality(impact_speed: float, drift_degrees: float) -> StringName:
	if impact_speed >= 16.0 or drift_degrees >= 60.0:
		return &"hard"
	if impact_speed >= 9.0 or drift_degrees >= 30.0:
		return &"sketchy"
	return &"clean"

func _restore_rolling_floor(incoming: Vector3, prior_normal: Vector3) -> void:
	# Sweep the real capsule rather than using a centre ray. Only correct a
	# millimetre-scale loss of contact with the same shallow roadway.
	if not is_instance_valid(rolling_contact_surface) or is_on_floor() or is_on_wall() or is_on_ceiling():
		return
	if safe_margin > ROLLING_CONTACT_GAP or incoming.length() > 8.0 or incoming.y > 0.060 or prior_normal.dot(up_direction) < 0.998:
		return
	var query := PhysicsTestMotionParameters3D.new()
	query.from = global_transform
	query.motion = -up_direction * ROLLING_CONTACT_GAP
	query.margin = safe_margin
	var result := PhysicsTestMotionResult3D.new()
	if not PhysicsServer3D.body_test_motion(get_rid(), query, result):
		return
	if result.get_collider() != rolling_contact_surface or result.get_collision_normal().dot(up_direction) < 0.998:
		return
	var snap := floor_snap_length
	floor_snap_length = ROLLING_CONTACT_GAP
	apply_floor_snap()
	floor_snap_length = snap

func _physics_process(delta: float) -> void:
	spawn_grace = maxf(0.0, spawn_grace - delta)
	var grounded := is_on_floor() and spawn_grace <= 0.0
	var prior_normal := get_floor_normal() if grounded else Vector3.UP
	var p_before := global_position
	var popped := false
	if grounded:
		var normal := prior_normal
		var turn := _rolling_steer(steer,velocity.length(),delta) * lerpf(1.9, 0.55, clampf(velocity.length() / 40.0, 0.0, 1.0))
		heading = heading.rotated(Vector3.UP, turn * delta).normalized()
		var tangent := heading.slide(normal).normalized()
		var v := velocity.slide(normal)
		v += (Vector3.DOWN * G).slide(normal) * delta
		v += tangent * maxf(0.0, throttle) * PUSH_ACCEL * delta
		# Resist lateral sliding, not downhill movement.
		v = v.lerp(tangent * v.dot(tangent), clampf(5.0 * delta, 0.0, 1.0))
		v = v.move_toward(Vector3.ZERO, ROLL_DRAG * delta)
		if throttle < 0:
			v = v.move_toward(Vector3.ZERO, 9.0 * -throttle * delta)
		velocity = v
		if jump_requested:
			velocity += normal * 4.8
			popped = true
	else:
		_steer_at_speed=0.0
		velocity += Vector3.DOWN * G * delta
	jump_requested = false
	velocity = velocity.limit_length(MAX_SPEED)
	var incoming := velocity
	var snap := floor_snap_length
	# A downhill ollie can separate from the bank while still moving down
	# in world space. Don't let the ordinary floor snap cancel the jump.
	if popped and incoming.dot(up_direction)<=0.0 and incoming.dot(prior_normal)>.001:
		floor_snap_length=0.0
	move_and_slide()
	floor_snap_length=snap
	if rolling_contact_surface != null and grounded and not popped:
		_restore_rolling_floor(incoming, prior_normal)
	var now_grounded := is_on_floor()
	# Carry rolling momentum along the changing ramp tangent. Do not
	# override wall/ceiling response, takeoff, or first landing contact.
	if grounded and now_grounded and not popped and not is_on_wall() and not is_on_ceiling():
		velocity = Quaternion(prior_normal, get_floor_normal()) * incoming
	if not now_grounded:
		airtime += delta
	elif not grounded_last and airtime > 0.15 and spawn_grace <= 0.0:
		landings += 1
		last_airtime = airtime
		max_airtime = maxf(max_airtime, airtime)
		var landing_normal := get_floor_normal()
		last_impact_speed = maxf(0.0, -incoming.dot(landing_normal))
		last_landing_quality = landing_quality(last_impact_speed, landing_drift_degrees(incoming, heading, landing_normal))
		max_impact_speed = maxf(max_impact_speed, last_impact_speed)
		airtime = 0.0
	elif now_grounded:
		airtime = 0.0
	grounded_last = now_grounded
	peak_speed = maxf(peak_speed, velocity.length())
	var up := get_floor_normal() if now_grounded else Vector3.UP
	var forward := heading.slide(up).normalized()
	if forward.length_squared() > 0.1:
		var right := up.cross(forward).normalized()
		var desired := Basis(right, up, forward).orthonormalized()
		_board_frame = _board_frame.slerp(desired,clampf(10.0*delta,0.0,1.0))
	var rolling := now_grounded and spawn_grace<=0.0
	_load.ground_cue(-_steer_at_speed, velocity.length(), rolling and throttle>=-.05,delta)
	board_visual.transform = Transform3D(_board_frame,Vector3.ZERO) * _load.correction(rolling)
	if is_instance_valid(_board_render):
		_board_render.advance_wheels(15 if rolling else 0,global_position-p_before,.12+MAX_SPEED*delta)

	if is_instance_valid(_trellis_visual):
		_trellis_visual.follow(delta, _steer_at_speed, throttle, rolling, airtime)
