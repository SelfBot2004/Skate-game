extends Node3D
const Rider = preload("res://scripts/rider.gd")
var r: SkateRider
var cam: Camera3D

func _ready() -> void:
	var pad := StaticBody3D.new()
	pad.position = Vector3(9,-0.5,0)
	add_child(pad)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(58,1,16)
	shape.shape = box
	pad.add_child(shape)
	var mesh := MeshInstance3D.new()
	var surface := BoxMesh.new()
	surface.size = box.size
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#51555a")
	surface.material = material
	mesh.mesh = surface
	pad.add_child(mesh)
	var sunlight := DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-45,-28,0)
	sunlight.shadow_enabled = true
	add_child(sunlight)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#a7bbcf")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#ccd3dc")
	env.environment.ambient_light_energy = 0.67
	add_child(env)
	r = Rider.new()
	add_child(r)
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	_restart()
	var ui := CanvasLayer.new()
	add_child(ui)
	var info := Label.new()
	info.position = Vector2(18,18)
	info.add_theme_color_override("font_color",Color.WHITE)
	info.add_theme_color_override("font_outline_color",Color.BLACK)
	info.add_theme_constant_override("outline_size",5)
	info.text = "BREAKWATER TIMBER JUMP   |   ↑ Push   ↓ Brake   ←/→ Steer   Space Ollie (optional)   R Retry"
	ui.add_child(info)

func _restart() -> void:
	r.reset_at($BreakwaterTimberJump/Approach.global_position)
	r.heading = Vector3.RIGHT
	r.velocity = Vector3.RIGHT * 3

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(r): return
	r.throttle = float(Input.is_physical_key_pressed(KEY_UP))-float(Input.is_physical_key_pressed(KEY_DOWN))
	r.steer = float(Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_LEFT))
	if r.position.y < -4.0 or absf(r.position.z) > 9.0 or r.position.x > 37.0:
		_restart()
	var target := r.position + Vector3(-6,3.3,4.3)
	cam.position = cam.position.lerp(target, .28)
	cam.look_at(r.position + Vector3(3,0.5,0))

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and is_instance_valid(r):
		if event.physical_keycode == KEY_R: _restart()
		if event.physical_keycode == KEY_SPACE: r.jump_requested = true
