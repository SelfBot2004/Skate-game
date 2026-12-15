class_name SkateRider
extends CharacterBody3D

const G := 9.81
const PUSH_ACCEL := 4.0
const ROLL_DRAG := 0.12
const MAX_SPEED := 75.0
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
var max_impact_speed := 0.0
var landings := 0
var spawn_grace := 0.0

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
	_mesh_box(Vector3(0.28, 0.075, 0.85), Vector3(0, -0.20, 0), Color("2d4e69"))
	for x in [-0.13, 0.13]:
		for z in [-0.29, 0.29]:
			_mesh_box(Vector3(0.08, 0.12, 0.12), Vector3(x, -0.26, z), Color("292e31"))
	# Temporary block-model rider; replace with rigged, animated mesh in phase 2.
	_mesh_box(Vector3(0.32, 0.55, 0.22), Vector3(0, 0.72, 0), Color("e28941"))
	_mesh_box(Vector3(0.22, 0.24, 0.22), Vector3(0, 1.12, 0), Color("ddba92"))
	for x in [-0.10, 0.10]:
		_mesh_box(Vector3(0.13, 0.65, 0.14), Vector3(x, 0.16, 0), Color("394c65"))

func _mesh_box(size: Vector3, pos: Vector3, color: Color) -> void:
	var instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	instance.mesh = box
	instance.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	instance.material_override = mat
	board_visual.add_child(instance)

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
	max_impact_speed = 0.0
	landings = 0
	spawn_grace = 0.3
	jump_requested = false

func _physics_process(delta: float) -> void:
	spawn_grace = maxf(0.0, spawn_grace - delta)
	var grounded := is_on_floor() and spawn_grace <= 0.0
	if grounded:
		var normal := get_floor_normal()
		var turn := steer * lerpf(1.9, 0.55, clampf(velocity.length() / 40.0, 0.0, 1.0))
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
			grounded = false
	else:
		velocity += Vector3.DOWN * G * delta
	jump_requested = false
	velocity = velocity.limit_length(MAX_SPEED)
	var incoming := velocity
	move_and_slide()
	var now_grounded := is_on_floor()
	if not now_grounded:
		airtime += delta
	elif not grounded_last and airtime > 0.15 and spawn_grace <= 0.0:
		landings += 1
		last_airtime = airtime
		max_airtime = maxf(max_airtime, airtime)
		last_impact_speed = maxf(0.0, -incoming.dot(get_floor_normal()))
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
		board_visual.basis = board_visual.basis.slerp(desired, clampf(10.0 * delta, 0.0, 1.0))
