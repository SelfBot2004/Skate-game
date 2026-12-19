extends Node3D

const RampScript = preload("res://scripts/ramp.gd")
const RiderScript = preload("res://scripts/rider.gd")
const ChasePose = preload("res://scripts/skate_camera_orbit.gd")
const ChaseClearance = preload("res://scripts/chase_camera_clearance.gd")
const DockPreview = preload("res://scripts/bd04_preview.gd")
const DockPractice = preload("res://scripts/bd04_practice_bank.gd")
const DOCK_SCENE := "res://examples/map_assets/breakwater_practice.tscn"
@export var dock_practice := false
var practice_bank: Node3D
var practice_city: Node3D
var _chase_pose := ChasePose.new()
var _chase_clearance := ChaseClearance.new()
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
var qa_kicker_pop := false
var qa_landings_at_pop := 0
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
var settings_panel: VBoxContainer
var records_label: Label
var records: Dictionary = {}
var records_dirty := false
var records_timer := 0.0
const RECORDS_PATH := "user://skatelab_records.cfg"
var control_opacity := 1.0
var graphics_mode := 1
var skater_preset := 0
var touch_targets: Dictionary = {}
var active_fingers: Dictionary = {}

func _ready() -> void:
	qa = not dock_practice and OS.get_cmdline_user_args().has("--qa")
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
	if dock_practice:
		practice_city = DockPreview.new()
		add_child(practice_city)
		practice_bank = DockPractice.new()
		add_child(practice_bank)
		if not practice_city.build() or not practice_bank.build():
			push_error("Breakwater Practice could not load; returning to the lab.")
			get_tree().change_scene_to_file.call_deferred("res://main.tscn")
			return
	else:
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
		rider.set_skater_preset(skater_preset)
		skater_preset = rider.skater_preset
		_load_records()
		_apply_graphics()
		Engine.max_fps = fps_cap
		_make_ui()
	_spawn(0 if qa or dock_practice else saved_spawn)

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
	if not qa:
		_capture_records()
		_flush_records()
	selected = clampi(index, 0, (DockPractice.SPAWN_NAMES.size() if dock_practice else HEIGHTS.size()) - 1)
	index = selected
	_clear_touch()
	if not qa and not dock_practice and saved_spawn != selected:
		saved_spawn = selected
		_save_settings()
	qa_elapsed = 0.0
	qa_kicker_pop = false
	qa_landings_at_pop = 0
	if dock_practice:
		rider.reset_at(practice_bank.spawn_point(index))
		rider.heading = Vector3.RIGHT
		rider.velocity = Vector3.RIGHT * (2.0 if index == 1 else 3.0)
	else:
		rider.reset_at(Vector3(index * 55.0, HEIGHTS[index] + 0.37, -7.0))
	if not qa:
		_update_records_label()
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
	for i in range(DockPractice.SPAWN_NAMES.size() if dock_practice else HEIGHTS.size()):
		var b := Button.new()
		b.text = DockPractice.SPAWN_NAMES[i] if dock_practice else "%dm" % int(HEIGHTS[i])
		b.custom_minimum_size = Vector2(94, 52)
		b.pressed.connect(_spawn.bind(i))
		selectors.add_child(b)
	var reset := Button.new()
	reset.text = "RETRY"
	reset.custom_minimum_size = Vector2(110, 52)
	reset.pressed.connect(func(): _spawn(selected))
	selectors.add_child(reset)
	var map_button := Button.new()
	map_button.text = "Ramp lab" if dock_practice else "Dock practice"
	map_button.custom_minimum_size = Vector2(125, 52)
	map_button.pressed.connect(func():
		_clear_touch()
		_flush_records()
		get_tree().change_scene_to_file("res://main.tscn" if dock_practice else DOCK_SCENE))
	selectors.add_child(map_button)
	var quick := HBoxContainer.new()
	top.add_child(quick)
	var settings_toggle := Button.new()
	settings_toggle.text = "Settings"
	settings_toggle.custom_minimum_size = Vector2(140, 52)
	settings_toggle.pressed.connect(_toggle_settings)
	quick.add_child(settings_toggle)
	pause_button = Button.new()
	pause_button.text = "Pause"
	pause_button.custom_minimum_size = Vector2(110, 52)
	pause_button.pressed.connect(func(): _set_paused(not paused))
	quick.add_child(pause_button)
	var record_toggle := Button.new()
	record_toggle.text = "Records"
	record_toggle.custom_minimum_size = Vector2(120, 52)
	record_toggle.pressed.connect(_toggle_records)
	quick.add_child(record_toggle)
	record_toggle.visible = not dock_practice
	records_label = Label.new()
	records_label.add_theme_font_size_override("font_size", 20)
	records_label.hide()
	top.add_child(records_label)
	settings_panel = VBoxContainer.new()
	top.add_child(settings_panel)
	var options := HBoxContainer.new()
	settings_panel.add_child(options)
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
	var camera_button := OptionButton.new()
	camera_button.custom_minimum_size = Vector2(150, 52)
	for title in ["Chase", "Close", "Wide"]:
		camera_button.add_item(title)
	camera_button.select(camera_mode)
	camera_button.item_selected.connect(_set_camera_mode)
	options.add_child(camera_button)
	var prefs := HBoxContainer.new()
	settings_panel.add_child(prefs)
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
	var visual := HBoxContainer.new()
	settings_panel.add_child(visual)
	var graphics := OptionButton.new()
	for label in ["Low resolution", "Balanced resolution"]:
		graphics.add_item(label)
	graphics.select(graphics_mode)
	graphics.item_selected.connect(_set_graphics)
	visual.add_child(graphics)
	var opacity := OptionButton.new()
	opacity.add_item("Solid buttons")
	opacity.add_item("Soft buttons")
	opacity.select(0 if control_opacity > 0.9 else 1)
	opacity.item_selected.connect(_set_opacity)
	visual.add_child(opacity)
	var skater_choice := OptionButton.new()
	skater_choice.name = "SkaterVisual"
	skater_choice.custom_minimum_size = Vector2(166, 52)
	for name: String in ["Prototype skater", "Blue skater", "Goth skater"]:
		skater_choice.add_item(name)
	if ResourceLoader.exists(RiderScript.TrellisVisual.ASSETS[3]):
		skater_choice.add_item("Laila")
	skater_choice.select(skater_preset)
	skater_choice.item_selected.connect(func(index: int):
		rider.set_skater_preset(index)
		skater_preset = rider.skater_preset
		skater_choice.select(skater_preset)
		_save_settings())
	visual.add_child(skater_choice)
	settings_panel.hide()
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
	touch_targets["OLLIE"] = jump
	_apply_control_layout()

func _hold_button(parent: Control, title: String, callback: Callable) -> void:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(112, 72)
	b.button_down.connect(callback.bind(true))
	b.button_up.connect(callback.bind(false))
	parent.add_child(b)
	touch_targets[title] = b

func _apply_control_layout() -> void:
	if not is_instance_valid(control_bar):
		return
	var size := Vector2(138, 88) if controls_large else Vector2(112, 72)
	for group in [steer_group, action_group]:
		for child in group.get_children():
			if child is Button:
				child.custom_minimum_size = size
	control_bar.offset_top = -116 if controls_large else -100
	control_bar.modulate.a = control_opacity
	control_bar.move_child(action_group if mirrored else steer_group, 0)
	control_bar.move_child(steer_group if mirrored else action_group, 2)

func _toggle_settings() -> void:
	settings_panel.visible = not settings_panel.visible
	if settings_panel.visible:
		_set_paused(true)

func _toggle_records() -> void:
	_capture_records()
	_update_records_label()
	records_label.visible = not records_label.visible

func _set_opacity(index: int) -> void:
	control_opacity = 0.6 if index == 1 else 1.0
	_apply_control_layout()
	_save_settings()

func _apply_graphics() -> void:
	get_viewport().scaling_3d_scale = 0.75 if graphics_mode == 0 else 1.0

func _set_graphics(index: int) -> void:
	graphics_mode = clampi(index, 0, 1)
	_apply_graphics()
	_save_settings()

func _load_records() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(RECORDS_PATH) != OK:
		return
	for h in HEIGHTS:
		var key := str(int(h))
		var speed: Variant = cfg.get_value(key, "speed_mps", 0.0)
		var air: Variant = cfg.get_value(key, "air_s", 0.0)
		records[key] = {
			"speed_mps": clampf(float(speed), 0.0, 75.0) if (speed is float or speed is int) and is_finite(float(speed)) else 0.0,
			"air_s": clampf(float(air), 0.0, 120.0) if (air is float or air is int) and is_finite(float(air)) else 0.0
		}

func _capture_records() -> void:
	if qa or dock_practice or not is_instance_valid(rider):
		return
	var key := str(int(HEIGHTS[selected]))
	var best: Dictionary = records.get(key, {"speed_mps": 0.0, "air_s": 0.0})
	var speed := rider.peak_speed
	var air := rider.max_airtime
	if not is_finite(speed) or not is_finite(air):
		return
	speed = clampf(speed, 0.0, 75.0)
	air = clampf(air, 0.0, 120.0)
	if speed > float(best["speed_mps"]) or air > float(best["air_s"]):
		best["speed_mps"] = maxf(float(best["speed_mps"]), speed)
		best["air_s"] = maxf(float(best["air_s"]), air)
		records[key] = best
		records_dirty = true

func _flush_records() -> void:
	if qa or not records_dirty:
		return
	var cfg := ConfigFile.new()
	for key in records:
		cfg.set_value(key, "speed_mps", records[key]["speed_mps"])
		cfg.set_value(key, "air_s", records[key]["air_s"])
	if cfg.save(RECORDS_PATH) == OK:
		records_dirty = false
	else:
		push_warning("SkateLab records could not be saved")

func _update_records_label() -> void:
	if dock_practice or not is_instance_valid(records_label):
		return
	var best: Dictionary = records.get(str(int(HEIGHTS[selected])), {"speed_mps": 0.0, "air_s": 0.0})
	var factor := 2.236936 if use_mph else 3.6
	var unit := "mph" if use_mph else "km/h"
	records_label.text = "%d m personal best • %.1f %s • %.2f s air" % [int(HEIGHTS[selected]), float(best["speed_mps"]) * factor, unit, float(best["air_s"])]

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
	_update_records_label()
	_save_settings()

func _set_fps(value: int) -> void:
	fps_cap = 60 if value == 60 else 30
	Engine.max_fps = fps_cap
	_save_settings()

func _set_paused(value: bool) -> void:
	if qa or dock_practice or not is_instance_valid(rider):
		return
	paused = value
	if paused:
		_capture_records()
		_flush_records()
	elif is_instance_valid(settings_panel):
		settings_panel.hide()
	_clear_touch()
	rider.set_physics_process(not paused)
	if is_instance_valid(pause_button):
		pause_button.text = "Resume" if paused else "Pause"
	if is_instance_valid(control_bar):
		control_bar.visible = not paused
	if is_instance_valid(hint_label):
		hint_label.text = "Paused • Resume when ready" if paused else "Choose a ramp • Push to skate • Ollie to jump"

func _touch_action_at(pos: Vector2) -> String:
	if paused or not is_instance_valid(control_bar) or not control_bar.is_visible_in_tree():
		return ""
	for action in touch_targets:
		var target: Button = touch_targets[action]
		if target.is_visible_in_tree() and target.get_global_rect().has_point(pos):
			return str(action)
	return ""

func _input(event: InputEvent) -> void:
	if qa or dock_practice or not is_instance_valid(rider):
		return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			var action := _touch_action_at(event.position)
			if not action.is_empty():
				active_fingers[event.index] = action
				if action == "OLLIE":
					rider.jump_requested = true
				get_viewport().set_input_as_handled()
		elif active_fingers.has(event.index):
			active_fingers.erase(event.index)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and active_fingers.has(event.index):
		var old: String = active_fingers[event.index]
		var action := _touch_action_at(event.position)
		active_fingers[event.index] = action
		if action == "OLLIE" and old != "OLLIE":
			rider.jump_requested = true
		get_viewport().set_input_as_handled()

func _finger_holds(action: String) -> bool:
	return active_fingers.values().has(action)

func _clear_touch() -> void:
	active_fingers.clear()
	touch_left = false
	touch_right = false
	touch_push = false
	touch_brake = false
	if is_instance_valid(rider):
		rider.throttle = 0.0
		rider.steer = 0.0
		rider.jump_requested = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not qa and is_instance_valid(rider):
		if is_instance_valid(settings_panel) and settings_panel.visible:
			settings_panel.hide()
		else:
			_set_paused(not paused)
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
	var opacity: Variant = cfg.get_value("game", "control_opacity", 1.0)
	var graphics: Variant = cfg.get_value("game", "graphics_mode", 1)
	if opacity is float or opacity is int:
		if is_finite(float(opacity)):
			control_opacity = 0.6 if float(opacity) < 0.9 else 1.0
	if graphics is int:
		graphics_mode = clampi(graphics, 0, 1)
	var skater_value: Variant = cfg.get_value("game", "skater_preset", 0)
	if skater_value is int:
		skater_preset = clampi(skater_value, 0, RiderScript.TrellisVisual.ASSETS.size() - 1)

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
	cfg.set_value("game", "control_opacity", control_opacity)
	cfg.set_value("game", "graphics_mode", graphics_mode)
	cfg.set_value("game", "skater_preset", skater_preset)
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
	if dock_practice:
		return not p.is_finite() or not practice_city.contains_world(p)
	# Stay within the ground's footprint; recover from invalid coordinates.
	return not p.is_finite() or p.y < -10.0 or p.x < -100.0 or p.x > 320.0 or p.z < -140.0 or p.z > 530.0

func _physics_process(delta: float) -> void:
	if not is_instance_valid(rider):
		return
	if qa:
		_run_qa(delta)
	elif not paused:
		var braking := touch_brake or _finger_holds("BRAKE") or Input.is_physical_key_pressed(KEY_S)
		var pushing := auto_push or touch_push or _finger_holds("PUSH") or Input.is_physical_key_pressed(KEY_W)
		rider.throttle = -1.0 if braking else (1.0 if pushing else 0.0)
		rider.steer = float(touch_right or _finger_holds("RIGHT") or Input.is_physical_key_pressed(KEY_D)) - float(touch_left or _finger_holds("LEFT") or Input.is_physical_key_pressed(KEY_A))
		if _outside_lab(rider.global_position) or not rider.velocity.is_finite():
			_spawn(selected)
		_capture_records()
		records_timer += delta
		if records_timer >= 5.0:
			records_timer = 0.0
			_flush_records()
		hud_elapsed += delta
		if hud_elapsed >= 0.1:
			hud_elapsed = 0.0
			var factor := 2.236936 if use_mph else 3.6
			var unit := "mph" if use_mph else "km/h"
			if show_stats:
				var spot: String = "BREAKWATER PRACTICE / " + String(DockPractice.SPAWN_NAMES[selected]) if dock_practice else "%d m ramp" % int(HEIGHTS[selected])
				stats.text = "SKATELAB   |   %s\n%.1f %s   •   Peak %.1f %s   •   Air %.2f s" % [spot, rider.velocity.length() * factor, unit, rider.peak_speed * factor, unit, rider.max_airtime]
				var grade := String(rider.last_landing_quality)
				stats.text += "\nLast landing: %s" % ("—" if grade.is_empty() else grade.capitalize())

			if is_instance_valid(records_label) and records_label.visible:
				_update_records_label()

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
	# Keep the original diagnostic framing independent of player view.
	if qa:
		var desired := target - rider.heading * distance + Vector3.UP * height
		camera.global_position = camera.global_position.lerp(desired,1.0-exp(-8.0*delta)) if camera_ready else desired
		camera_ready=true
		camera.look_at(target+Vector3.UP*.7+rider.heading*2.0)
		return
	var heading := rider.heading
	if rider.is_on_floor():
		var tangent := heading.slide(rider.get_floor_normal())
		if tangent.length_squared()>.01: heading=tangent.normalized()
	if not camera_ready:
		_chase_pose.prime(target,rider.heading,heading.y)
		_chase_clearance.reset()
	var boom := _chase_pose.step(target,heading,delta,false)
	var ideal := _chase_pose.focus-boom*distance+Vector3.UP*height
	var anchor := target+Vector3.UP*1.25
	var eye := _chase_clearance.resolve(rider.get_world_3d().direct_space_state,anchor,ideal,rider.get_rid(),rider.collision_mask,delta,camera.near)
	var lead := smoothstep(.68,2.25,eye.distance_to(anchor))
	camera.global_position=eye
	var aim := target+Vector3.UP*lerpf(.95,.7,lead)+_chase_pose.chase_aim_heading()*1.25*lead
	if (aim-eye).cross(Vector3.UP).length_squared()>.00001:
		camera.look_at(aim)
	camera_ready=true

func _run_qa(delta: float) -> void:
	if qa_finished:
		return
	qa_elapsed += delta
	var run: float = RUNS[selected]
	var height: float = HEIGHTS[selected]
	var lip := run + 22.0 + clampf(height * 0.8, 7.0, 24.0)
	var braking_zone := height >= 150.0 and rider.global_position.z > run - 135.0
	# Normal controls only. The highest kicker needs braking to leave enough runout.
	rider.throttle = 0.0 if qa_kicker_pop else (-1.0 if braking_zone and rider.velocity.length() > 30.0 else 1.0)
	rider.steer = 0.0
	var p := rider.global_position
	if not qa_kicker_pop and p.z >= lip - 2.0 and p.z < lip and rider.is_on_floor():
		qa_landings_at_pop = rider.landings
		rider.jump_requested = true
		qa_kicker_pop = true
	var invalid := not p.is_finite() or not rider.velocity.is_finite() or p.y < -2.0
	var complete: bool = p.z > RUNS[selected] + 85.0 and qa_kicker_pop and rider.landings > qa_landings_at_pop and rider.is_on_floor()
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
