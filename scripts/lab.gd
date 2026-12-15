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
var paused := false
var pause_button: Button
var camera_mode := 0
var use_mph := false
var fps_cap := 30
var controls_large := true
var mirrored := false
var control_bar: HBoxContainer
var steer_group: HBoxContainer
var action_group: HBoxContainer
var hud_elapsed := 0.0
var hint_label: Label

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
		Engine.max_fps = fps_cap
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
	pause_button = Button.new()
	pause_button.text = "Pause"
	pause_button.custom_minimum_size = Vector2(110, 52)
	pause_button.pressed.connect(func(): _set_paused(not paused))
	options.add_child(pause_button)
	var camera_button := OptionButton.new()
	camera_button.custom_minimum_size = Vector2(150, 52)
	for title in ["Chase", "Close", "Wide"]:
		camera_button.add_item(title)
	camera_button.select(camera_mode)
	camera_button.item_selected.connect(_set_camera_mode)
	options.add_child(camera_button)
	var prefs := HBoxContainer.new()
	top.add_child(prefs)
	var units := CheckButton.new()
	units.text = "mph"
	units.set_pressed_no_signal(use_mph)
	units.toggled.connect(_set_units)
	prefs.add_child(units)
	var fps := OptionButton.new()
	fps.add_item("30 FPS")
	fps.add_item("60 FPS")
	fps.select(0 if fps_cap == 30 else 1)
	fps.item_selected.connect(func(index): _set_fps(30 if index == 0 else 60))
	prefs.add_child(fps)
	var large := CheckButton.new()
	large.text = "Large controls"
	large.set_pressed_no_signal(controls_large)
	large.toggled.connect(_set_large_controls)
	prefs.add_child(large)
	var mirror := CheckButton.new()
	mirror.text = "Mirror"
	mirror.set_pressed_no_signal(mirrored)
	mirror.toggled.connect(_set_mirrored)
	prefs.add_child(mirror)
	hint_label = Label.new()
	hint_label.text = "Choose a ramp • Push to skate • Ollie to jump"
	hint_label.add_theme_font_size_override("font_size", 18)
	top.add_child(hint_label)
	var bottom := HBoxContainer.new()
	control_bar = bottom
	root.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 25
	bottom.offset_right = -25
	bottom.offset_top = -100
	bottom.offset_bottom = -25
	steer_group = HBoxContainer.new()
	bottom.add_child(steer_group)
	_hold_button(steer_group, "LEFT", func(v): touch_left = v)
	_hold_button(steer_group, "RIGHT", func(v): touch_right = v)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(spacer)
	action_group = HBoxContainer.new()
	bottom.add_child(action_group)
	_hold_button(action_group, "BRAKE", func(v): touch_brake = v)
	_hold_button(action_group, "PUSH", func(v): touch_push = v)
	var jump := Button.new()
	jump.text = "OLLIE"
	jump.custom_minimum_size = Vector2(112, 72)
	jump.button_down.connect(func():
		if not paused:
			rider.jump_requested = true
	)
	action_group.add_child(jump)
	_apply_control_layout()

func _hold_button(parent: Control, title: String, callback: Callable) -> void:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(112, 72)
	b.button_down.connect(callback.bind(true))
	b.button_up.connect(callback.bind(false))
	parent.add_child(b)

func _apply_control_layout() -> void:
	if not is_instance_valid(control_bar):
		return
	var size := Vector2(138, 88) if controls_large else Vector2(112, 72)
	for group in [steer_group, action_group]:
		for child in group.get_children():
			if child is Button:
				child.custom_minimum_size = size
	control_bar.offset_top = -116 if controls_large else -100
	control_bar.move_child(action_group if mirrored else steer_group, 0)
	control_bar.move_child(steer_group if mirrored else action_group, 2)

func _set_large_controls(value: bool) -> void:
	controls_large = value
	_clear_touch()
	_apply_control_layout()
	_save_settings()

func _set_mirrored(value: bool) -> void:
	mirrored = value
	_clear_touch()
	_apply_control_layout()
	_save_settings()

func _set_camera_mode(index: int) -> void:
	camera_mode = clampi(index, 0, 2)
	camera_ready = false
	_save_settings()

func _set_units(value: bool) -> void:
	use_mph = value
	_save_settings()

func _set_fps(value: int) -> void:
	fps_cap = 60 if value == 60 else 30
	Engine.max_fps = fps_cap
	_save_settings()

func _set_paused(value: bool) -> void:
	if qa or not is_instance_valid(rider):
		return
	paused = value
	_clear_touch()
	rider.set_physics_process(not paused)
	if is_instance_valid(pause_button):
		pause_button.text = "Resume" if paused else "Pause"
	if is_instance_valid(control_bar):
		control_bar.visible = not paused
	if is_instance_valid(hint_label):
		hint_label.text = "Paused • Resume when ready" if paused else "Choose a ramp • Push to skate • Ollie to jump"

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
		if not qa and is_instance_valid(rider):
			_set_paused(true)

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
	var cam: Variant = cfg.get_value("game", "camera_mode", 0)
	var mph: Variant = cfg.get_value("game", "use_mph", false)
	var cap: Variant = cfg.get_value("game", "fps_cap", 30)
	var big: Variant = cfg.get_value("game", "controls_large", true)
	var mirror: Variant = cfg.get_value("game", "mirrored", false)
	if cam is int:
		camera_mode = clampi(cam, 0, 2)
	if mph is bool:
		use_mph = mph
	if cap is int:
		fps_cap = 60 if cap == 60 else 30
	if big is bool:
		controls_large = big
	if mirror is bool:
		mirrored = mirror

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "auto_push", auto_push)
	cfg.set_value("game", "show_stats", show_stats)
	cfg.set_value("game", "last_spawn", saved_spawn)
	cfg.set_value("game", "camera_mode", camera_mode)
	cfg.set_value("game", "use_mph", use_mph)
	cfg.set_value("game", "fps_cap", fps_cap)
	cfg.set_value("game", "controls_large", controls_large)
	cfg.set_value("game", "mirrored", mirrored)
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
	elif not paused:
		var braking := touch_brake or Input.is_physical_key_pressed(KEY_S)
		var pushing := auto_push or touch_push or Input.is_physical_key_pressed(KEY_W)
		rider.throttle = -1.0 if braking else (1.0 if pushing else 0.0)
		rider.steer = float(touch_right or Input.is_physical_key_pressed(KEY_D)) - float(touch_left or Input.is_physical_key_pressed(KEY_A))
		if _outside_lab(rider.global_position) or not rider.velocity.is_finite():
			_spawn(selected)
		hud_elapsed += delta
		if show_stats and hud_elapsed >= 0.1:
			hud_elapsed = 0.0
			var factor := 2.236936 if use_mph else 3.6
			var unit := "mph" if use_mph else "km/h"
			stats.text = "SKATELAB   |   %d m ramp\n%.1f %s   •   Peak %.1f %s   •   Air %.2f s" % [int(HEIGHTS[selected]), rider.velocity.length() * factor, unit, rider.peak_speed * factor, unit, rider.max_airtime]

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE and not qa:
			_set_paused(not paused)
		elif event.physical_keycode == KEY_SPACE and not paused:
			rider.jump_requested = true
		elif event.physical_keycode == KEY_R:
			_spawn(selected)

func _process(delta: float) -> void:
	if not is_instance_valid(rider) or not is_instance_valid(camera):
		return
	var target := rider.global_position
	var distance := 5.8
	var height := 3.2
	if not qa:
		if camera_mode == 1:
			distance = 3.8
			height = 2.1
		elif camera_mode == 2:
			distance = 9.0
			height = 5.0
	var desired := target - rider.heading * distance + Vector3.UP * height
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
