extends Node3D

const RampScript = preload("res://scripts/ramp.gd")
const RiderScript = preload("res://scripts/rider.gd")
const HEIGHTS := [3.0, 15.0, 35.0, 80.0, 150.0]
const RUNS := [12.0, 40.0, 85.0, 180.0, 330.0]
var rider: SkateRider
var camera: Camera3D
var stats: Label
var selected := 0
var touch_push := false
var touch_brake := false
var touch_left := false
var touch_right := false
var qa := false
var qa_elapsed := 0.0
var qa_reports: Array[Dictionary] = []
var qa_finished := false
var camera_ready := false
const SETTINGS_PATH := "user://skatelab_settings.cfg"
var auto_push := false
var show_stats := true
var saved_spawn := 0

func _ready() -> void:
	qa = OS.get_cmdline_user_args().has("--qa")
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("a5c9e2")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d3e3f2")
	env.ambient_light_energy = 0.8
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = false
	add_child(sun)
	_make_ground()
	for i in range(HEIGHTS.size()):
		var ramp := RampScript.new()
		ramp.position.x = i * 55.0
		add_child(ramp)
		ramp.build(HEIGHTS[i], RUNS[i])
	rider = RiderScript.new()
	add_child(rider)
	camera = Camera3D.new()
	camera.fov = 76.0
	camera.far = 1500.0
	camera.current = true
	add_child(camera)
	if not qa:
		_load_settings()
		_make_ui()
	_spawn(0 if qa else saved_spawn)

func _make_ground() -> void:
	var ground := StaticBody3D.new()
	ground.position = Vector3(110, -0.5, 210)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(420, 1, 700)
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("6f8e71")
	mesh.material_override = mat
	ground.add_child(mesh)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	col.shape = shape
	ground.add_child(col)
	add_child(ground)

func _spawn(index: int) -> void:
	selected = clampi(index, 0, HEIGHTS.size() - 1)
	index = selected
	_clear_touch()
	if not qa and saved_spawn != selected:
		saved_spawn = selected
		_save_settings()
	qa_elapsed = 0.0
	rider.reset_at(Vector3(index * 55.0, HEIGHTS[index] + 0.37, -7.0))
	camera_ready = false

func _make_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var top := VBoxContainer.new()
	root.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	top.position = Vector2(30, 20)
	stats = Label.new()
	stats.add_theme_font_size_override("font_size", 24)
	top.add_child(stats)
	stats.visible = show_stats
	var selectors := HBoxContainer.new()
	top.add_child(selectors)
	for i in range(HEIGHTS.size()):
		var b := Button.new()
		b.text = "%dm" % int(HEIGHTS[i])
		b.custom_minimum_size = Vector2(94, 52)
		b.pressed.connect(_spawn.bind(i))
		selectors.add_child(b)
	var reset := Button.new()
	reset.text = "RESET"
	reset.custom_minimum_size = Vector2(110, 52)
	reset.pressed.connect(func(): _spawn(selected))
	selectors.add_child(reset)
	var options := HBoxContainer.new()
	top.add_child(options)
	var auto_button := CheckButton.new()
	auto_button.text = "Auto push"
	auto_button.custom_minimum_size = Vector2(150, 52)
	auto_button.set_pressed_no_signal(auto_push)
	auto_button.toggled.connect(_set_auto_push)
	options.add_child(auto_button)
	var hud_button := CheckButton.new()
	hud_button.text = "Stats"
	hud_button.custom_minimum_size = Vector2(120, 52)
	hud_button.set_pressed_no_signal(show_stats)
	hud_button.toggled.connect(_set_show_stats)
	options.add_child(hud_button)
	var bottom := HBoxContainer.new()
	root.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 25
	bottom.offset_right = -25
	bottom.offset_top = -100
	bottom.offset_bottom = -25
	_hold_button(bottom, "LEFT", func(v): touch_left = v)
	_hold_button(bottom, "RIGHT", func(v): touch_right = v)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(spacer)
	_hold_button(bottom, "BRAKE", func(v): touch_brake = v)
	_hold_button(bottom, "PUSH", func(v): touch_push = v)
	var jump := Button.new()
	jump.text = "OLLIE"
	jump.custom_minimum_size = Vector2(112, 72)
	jump.button_down.connect(func(): rider.jump_requested = true)
	bottom.add_child(jump)

func _hold_button(parent: Control, title: String, callback: Callable) -> void:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(112, 72)
	b.button_down.connect(callback.bind(true))
	b.button_up.connect(callback.bind(false))
	parent.add_child(b)

func _clear_touch() -> void:
	touch_left = false
	touch_right = false
	touch_push = false
	touch_brake = false
	if is_instance_valid(rider):
		rider.throttle = 0.0
		rider.steer = 0.0
		rider.jump_requested = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_clear_touch()

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	var push_value: Variant = cfg.get_value("game", "auto_push", false)
	var stats_value: Variant = cfg.get_value("game", "show_stats", true)
	var spawn_value: Variant = cfg.get_value("game", "last_spawn", 0)
	if push_value is bool:
		auto_push = push_value
	if stats_value is bool:
		show_stats = stats_value
	if spawn_value is int:
		saved_spawn = clampi(spawn_value, 0, HEIGHTS.size() - 1)

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "auto_push", auto_push)
	cfg.set_value("game", "show_stats", show_stats)
	cfg.set_value("game", "last_spawn", saved_spawn)
	if cfg.save(SETTINGS_PATH) != OK:
		push_warning("SkateLab settings could not be saved")

func _set_auto_push(value: bool) -> void:
	auto_push = value
	_save_settings()

func _set_show_stats(value: bool) -> void:
	show_stats = value
	stats.visible = value
	_save_settings()

func _outside_lab(p: Vector3) -> bool:
	# Stay within the ground's footprint; recover from invalid coordinates.
	return not p.is_finite() or p.y < -10.0 or p.x < -100.0 or p.x > 320.0 or p.z < -140.0 or p.z > 530.0

func _physics_process(delta: float) -> void:
	if not is_instance_valid(rider):
		return
	if qa:
		_run_qa(delta)
	else:
		var braking := touch_brake or Input.is_physical_key_pressed(KEY_S)
		var pushing := auto_push or touch_push or Input.is_physical_key_pressed(KEY_W)
		rider.throttle = -1.0 if braking else (1.0 if pushing else 0.0)
		rider.steer = float(touch_right or Input.is_physical_key_pressed(KEY_D)) - float(touch_left or Input.is_physical_key_pressed(KEY_A))
		if _outside_lab(rider.global_position) or not rider.velocity.is_finite():
			_spawn(selected)
		if show_stats:
			stats.text = "SKATELAB   |   %d m ramp\n%.1f km/h   •   Peak %.1f km/h   •   Air %.2f s" % [int(HEIGHTS[selected]), rider.velocity.length() * 3.6, rider.peak_speed * 3.6, rider.max_airtime]

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			rider.jump_requested = true
		elif event.physical_keycode == KEY_R:
			_spawn(selected)

func _process(delta: float) -> void:
	if not is_instance_valid(rider) or not is_instance_valid(camera):
		return
	var target := rider.global_position
	var desired := target - rider.heading * 5.8 + Vector3.UP * 3.2
	if not camera_ready:
		camera.global_position = desired
		camera_ready = true
	else:
		camera.global_position = camera.global_position.lerp(desired, 1.0 - exp(-8.0 * delta))
	camera.look_at(target + Vector3.UP * 0.7 + rider.heading * 2.0)

func _run_qa(delta: float) -> void:
	if qa_finished:
		return
	qa_elapsed += delta
	rider.throttle = 1.0 if qa_elapsed < 1.0 else 0.0
	rider.steer = 0.0
	var p := rider.global_position
	var invalid := not p.is_finite() or not rider.velocity.is_finite() or p.y < -2.0
	var complete := p.z > RUNS[selected] + 85.0
	if invalid or complete or qa_elapsed >= 45.0:
		var result := {"height_m": HEIGHTS[selected], "elapsed_s": qa_elapsed, "peak_kmh": rider.peak_speed * 3.6, "max_airtime_s": rider.max_airtime, "max_impact_mps": rider.max_impact_speed, "landings": rider.landings, "end_z_m": p.z, "passed": not invalid and complete and rider.peak_speed > 2.0 and rider.landings > 0}
		qa_reports.append(result)
		print("SKATELAB_QA ", JSON.stringify(result))
		if selected + 1 < HEIGHTS.size():
			_spawn(selected + 1)
		else:
			qa_finished = true
			var passed := true
			for report in qa_reports:
				passed = passed and report.passed
			var f := FileAccess.open("user://physics_qa.json", FileAccess.WRITE)
			if f:
				f.store_string(JSON.stringify(qa_reports, "\t"))
			get_tree().quit(0 if passed else 1)
