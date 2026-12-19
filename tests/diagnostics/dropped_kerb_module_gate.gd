extends SceneTree
const TAPER := preload("res://examples/breakwater_r74/streets/kerbs/DroppedKerbModule.tscn")
const STRAIGHT := preload("res://examples/breakwater_r74/streets/kerbs/StraightKerbModule.tscn")
const PROFILE := preload("res://examples/breakwater_r74/streets/kerbs/dropped_kerb_module.gd")
var checks := 0
var failures: Array[String] = []
var maximum_error_m := 0.

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool,label: String) -> void:
	checks += 1
	if not ok: failures.append(label)

func cast(space: PhysicsDirectSpaceState3D,a:Vector3,b:Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func _run() -> void:
	var module := TAPER.instantiate() as PROFILE
	module.native_collision = true
	root.add_child(module)
	var art := TAPER.instantiate() as PROFILE
	art.position.x = 20.
	root.add_child(art)
	var straight := STRAIGHT.instantiate() as PROFILE
	straight.position.x = 30.
	straight.native_collision = true
	root.add_child(straight)
	for i in 4: await physics_frame
	var world := root.world_3d.direct_space_state
	check(module.installed and art.installed and straight.installed,"all three native module fixtures instantiated")
	check(not art.native_collision and art.find_children("*","StaticBody3D",true,false).is_empty(),"default art-only cannot create overlapping floor")
	check(not straight.tactile and straight.tactile_count==0,"plain stone preset has no tactile geometry")
	var body:=module.get_node("GeneratedKerbs/KerbPavingCollision") as StaticBody3D
	var visible := module.get_node("GeneratedKerbs/VisualTactileStuds") as MultiMeshInstance3D
	check(visible.multimesh.instance_count==module.tactile_count and module.tactile_count>=140,"instanced visual dome grid")
	var z_cut_positions: Array[float] = [.008,.024,.036,.087,.142,.235,.279,.337,.562,.654,.745,.917,1.027,1.1,1.25,1.48,1.67,1.799]
	var swept_columns := 0
	for i in 51:
		var x := lerpf(-module.half_length()+.003,module.half_length()-.003,float(i)/50.)
		for z: float in z_cut_positions:
			var result := cast(world,Vector3(x,1.5,z),Vector3(x,-.4,z))
			var exact: bool = not result.is_empty() and result.collider == body
			check(exact,"exact grade ray %.3f/%.3f" % [x,z])
			if not exact: continue
			var delta := absf(result.position.y-module.deck(x,z))
			maximum_error_m = maxf(maximum_error_m,delta)
			check(delta<.00045,"measured analytic grade %.3f/%.3f delta %.6f" % [x,z,delta])
			var beneath := PhysicsRayQueryParameters3D.create(result.position-Vector3.UP*.001,Vector3(x,-.3,z),1)
			check(world.intersect_ray(beneath).is_empty(),"no hidden double floor %.3f/%.3f" % [x,z])
			swept_columns += 1
	for side: float in [-1.,1.]:
		var low := cast(world,Vector3(side*.30,.015,-.30),Vector3(side*.30,.015,.06))
		check(low.is_empty(),"15mm roadway ray clears the 8mm throat lip")
		var low_block := cast(world,Vector3(side*.30,.005,-.30),Vector3(side*.30,.005,.06))
		check(not low_block.is_empty() and low_block.collider==body,"measured positive 8mm lip has physical front fascia")
		var reg := cast(world,Vector3(side*2.15,.068,-.30),Vector3(side*2.15,.068,.05))
		check(not reg.is_empty() and reg.collider==body,"ordinary curb frontage above roadway")
		var mid := cast(world,Vector3(side*1.35,.060,-.30),Vector3(side*1.35,.060,.028))
		check(not mid.is_empty() and mid.collider==body,"taper midpoint still reflects elevation")
		var sh := cast(world,Vector3(30.+side*.3,.068,-.30),Vector3(30.+side*.3,.068,.05))
		check(not sh.is_empty() and sh.collider==straight.get_node("GeneratedKerbs/KerbPavingCollision"),"straight preset physically full-height")
	check(module.tactile_origins.size()==visible.multimesh.instance_count,"measured transforms used for instancing")
	for p: Vector3 in module.tactile_origins:
		check(absf(p.x)<module.throat_m*.5 and p.z>.23 and p.z<1.03,"stud inside measured tile bed")
		var h := cast(world,p+Vector3.UP*.10,p-Vector3.UP*.10)
		check(not h.is_empty() and absf(p.y - h.position.y- .0025)<.00010,"stud geometry not in physics collision %s %s" % [p, str(h.get("position", "missing"))])
	check(absf(module.crowned_height(1.35)-.0665)<.00001,"linear .125 to .008 lip over 1.20m")
	check(absf(module.deck(0.,module.path_depth_m)-.136)<.00001,"back walk tie plane")
	print("DROPPED_KERB_MODULE ",JSON.stringify({"checks":checks,"failures":failures,"native_profile_columns":swept_columns,
		"max_native_height_error_mm":maximum_error_m*1000.,"tactile_instances":module.tactile_count,
		"dimensions_m":{"lower_throat":module.throat_m,"each_taper":module.taper_m,"max_length":2.*module.half_length(),
			"kerb_upstand":module.upstand_m,"throat_lip":module.throat_lip_m,"depth":module.path_depth_m,
			"stud_visual_height":.005,"stud_physical_height":0.},
		"scope":"Module only; isolated native fixture, no route open or accessibility certification."}))
	quit(int(not failures.is_empty()))
