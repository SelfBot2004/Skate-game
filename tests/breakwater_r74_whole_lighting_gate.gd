extends SceneTree

const PREFIX := "res://examples/breakwater_r74/"
const FULL := PREFIX+"BreakwaterR74WholeDistrictQA.tscn"
const CONTROLS := [PREFIX+"BreakwaterR74H03BowlQA.tscn",PREFIX+"BreakwaterR74FreightDistrictQA.tscn"]
const ENV := preload("res://examples/breakwater_r74/lighting/WholeDistrictCoastalDay.tres")
var checked := 0
var failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func check(value: bool, reason: String) -> void:
	checked+=1
	if not value: failures.append(reason)

func _instantiate(uri: String) -> Node3D:
	var packed := load(uri) as PackedScene
	if packed == null:
		return null
	var view := SubViewport.new()
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(view)
	var region := packed.instantiate() as Node3D
	view.add_child(region)
	return region

func _run() -> void:
	var a := _instantiate(FULL)
	if a==null:
		printerr("Missing private whole-district scene")
		quit(2)
		return
	var light := a.get_node_or_null("KeyLight") as DirectionalLight3D
	var sky := a.get_node_or_null("Environment") as WorldEnvironment
	check(a.find_children("*","DirectionalLight3D",true,false).size()==1,"added duplicate main lighting")
	check(a.find_children("*","WorldEnvironment",true,false).size()==1,"added duplicate world environment")
	check(light != null and light.shadow_enabled and is_equal_approx(light.directional_shadow_max_distance,155.),"private shadow focus missing")
	check(light != null and is_equal_approx(light.light_energy,1.06),"unexpected key light intensity")
	check(sky!=null and sky.environment==ENV and ENV.background_mode==Environment.BG_SKY and ENV.sky!=null,"coastal shader not installed")
	check(ENV.ambient_light_source==Environment.AMBIENT_SOURCE_COLOR and 0.0<ENV.ambient_light_energy and ENV.ambient_light_energy<1.0,"ambient fill not bounded")
	check(ENV.fog_enabled and 0.0<ENV.fog_density and ENV.fog_density<.001,"not restrained aerial haze")
	check(ENV.sky.process_mode!=Sky.PROCESS_MODE_REALTIME and ENV.sky.radiance_size <= Sky.RADIANCE_SIZE_128,"not a bounded static sky")
	var shader := ENV.sky.sky_material as ShaderMaterial
	check(shader!=null and shader.shader!=null and not shader.shader.code.contains("TIME"),"requires time/continuous regeneration")
	var sun_dir: Vector3 = shader.get_shader_parameter("sun_direction") if shader != null else Vector3.ZERO
	check(light != null and sun_dir.normalized().dot(light.global_basis.z.normalized())>.9999,"sky highlight not aligned with key light")
	for uri: String in CONTROLS:
		var s := _instantiate(uri)
		if s==null:
			check(false,"missing reference study "+uri)
			continue
		var old_sky := s.get_node("Environment") as WorldEnvironment
		var old_light := s.get_node("KeyLight") as DirectionalLight3D
		check(old_sky.environment!=ENV and old_sky.environment.background_mode == Environment.BG_COLOR,
			"changed earlier backdrop")
		check(old_light.rotation_degrees.is_equal_approx(Vector3(-48,-28,0)) and is_equal_approx(old_light.light_energy,.9),
			"changed earlier light")
		s.get_parent().queue_free()
	for i in 2: await process_frame
	print("R74_WHOLE_LIGHTING ",JSON.stringify({"checks":checked,"failures":failures,"profile":ENV.resource_path,
		"sun_alignment":sun_dir.normalized().dot(light.global_basis.z.normalized()) if light!=null else 0.0,
		"coverage":"headless resource and scene isolation, not visual or phone QA"}))
	a.get_parent().queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
