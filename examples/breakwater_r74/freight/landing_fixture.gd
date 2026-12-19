extends SceneTree
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene_path: String = get_script().resource_path.get_base_dir().path_join("B25ClosedLanding.tscn")
	var scene := load(scene_path) as PackedScene
	if scene == null:
		push_error("B25 scene could not load")
		quit(1)
		return
	var view := scene.instantiate()
	root.add_child(view)
	var t: Node3D = view.get_node("TerrainReplacement")
	var shell := view.get_node("Architecture")
	var pad := t.get_node_or_null("B25ClosedLandingCollision") as StaticBody3D
	var terrain_body := t.get_node_or_null("MacroFormationCollision") as StaticBody3D
	var camera := view.get_node_or_null("B25NorthLandingReviewCamera") as Camera3D
	var landing_view := t.get_node_or_null("B25ClosedLandingSurface") as MeshInstance3D
	if not t.preflight_ok or pad == null or terrain_body == null or pad.collision_layer != 1 or terrain_body.collision_layer != 1 or camera == null or not camera.current or landing_view == null:
		push_error("B25 preflight, camera or normal world collision layer missing")
		quit(1)
		return
	var material := landing_view.material_override as StandardMaterial3D
	if material == null or material.albedo_texture == null or material.normal_texture == null:
		push_error("B25 staged concrete resources missing")
		quit(1)
		return
	# Verify the public scene loads on normal world collision layer prior to
	# splitting layers for QA-only proof of one surface at each sample.
	for n in 4:
		await physics_frame
	var normal_world_floor := _height(root.world_3d.direct_space_state,-449.,-1.1,1)
	if absf(normal_world_floor-1.159)>.0002 or t.preflight({}, {}, {}):
		push_error("B25 default world physics or fail-closed preflight broken")
		quit(1)
		return
	var normal_state := root.world_3d.direct_space_state
	var body_capsule := CapsuleShape3D.new()
	body_capsule.radius=.22
	body_capsule.height=1.65
	var q_world := PhysicsShapeQueryParameters3D.new()
	q_world.shape=body_capsule
	q_world.collision_mask=1
	q_world.transform=Transform3D(Basis.IDENTITY,Vector3(-449,2.019,-1.2))
	q_world.motion=Vector3(0,0,2.5)
	var normal_door_blocked := normal_state.cast_motion(q_world)[0] < .8
	var toe_y := _height(normal_state,-443.05,-1.76,1)
	var approach_start := Vector3(-443.05,toe_y+.86,-1.76)
	var approach_finish := Vector3(-449.,2.019,-1.1)
	q_world.transform=Transform3D(Basis.IDENTITY,approach_start)
	q_world.motion = approach_finish-approach_start
	var normal_approach_clear := normal_state.cast_motion(q_world)[0] > .999
	if not normal_door_blocked or not normal_approach_clear:
		push_error("B25 normal world collision mask did not block the door / permit the approach")
		quit(1)
		return
	pad.collision_layer=2
	for n in shell.find_children("*","StaticBody3D",true,false):
		n.collision_layer = 4
	for n in 4:
		await physics_frame
	var state := root.world_3d.direct_space_state
	var checks := 0
	var bad := []
	var worst_exact := 0.0
	var seam_max := 0.0
	var threshold_max := 0.0
	for i in 89:
		var x := lerpf(-452.49,-441.51,float(i)/88.0)
		for j in 28:
			var z := lerpf(-4.99,-.01,float(j)/27.0)
			var r := _height(state,x,z,2)
			var want: float = t.surface_y(x,z)
			var error := absf(r-want)
			worst_exact = maxf(worst_exact,error)
			checks += 1
			if error > .004 or is_finite(_height(state,x,z,1)):
				bad.append(["cut",x,z,error])
	for j in 94:
		var z := lerpf(-4.99,-.01,float(j)/93.0)
		for x in [-452.5,-441.5]:
			var direction := 1.0 if x < -450 else -1.0
			var inner := _height(state,x+direction*.001,z,2)
			var outer := _height(state,x-direction*.001,z,1)
			var delta := absf(inner-outer)
			checks += 1
			seam_max = maxf(seam_max,delta)
			if delta > .001 or is_finite(_height(state,x+direction*.001,z,1)) or is_finite(_height(state,x-direction*.001,z,2)):
				bad.append(["side seam",x,z,delta])
	for i in 111:
		var x := lerpf(-452.49,-441.51,float(i)/110.0)
		var delta := absf(_height(state,x,-4.999,2)-_height(state,x,-5.001,1))
		seam_max = maxf(seam_max,delta)
		checks += 1
		if delta > .001 or is_finite(_height(state,x,-4.999,1)) or is_finite(_height(state,x,-5.001,2)):
			bad.append(["north seam",x,delta])
	for i in 19:
		var x := lerpf(-449.9,-448.1,float(i)/18.0)
		for j in 21:
			var z := lerpf(-2.1,-.01,float(j)/20.0)
			var delta := absf(_height(state,x,z,2)-1.159)
			threshold_max = maxf(threshold_max,delta)
			checks += 1
			if delta > .0002:
				bad.append(["landing control",x,z,delta])
	# Verify the landing stays at the door datum into the recess, with no
	# buried duplicate terrain; the deck stops at the locked leaf front.
	for i in 14:
		var x := lerpf(-449.64,-448.36,float(i)/13.0)
		for j in 12:
			var z := lerpf(.001,.478,float(j)/11.0)
			checks += 1
			if absf(_height(state,x,z,2)-1.159)>.0002 or is_finite(_height(state,x,z,1)):
				bad.append(["recess sill",x,z])
	var leaf := state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-449,1.8,-.3),Vector3(-449,1.8,.65),4))
	checks += 1
	if leaf.is_empty() or String(leaf.collider.name) != "ClosedPreviewDoor" or absf(leaf.position.z-.48)>.002:
		bad.append(["locked leaf",leaf])
	# Sweep torso from external path into the *actual* closed door collider.
	var capsule := CapsuleShape3D.new()
	capsule.radius = .22
	capsule.height = 1.65
	var door_blockers := 0
	for x in [-449.4,-449.2,-449.,-448.8,-448.6]:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = capsule
		q.transform = Transform3D(Basis.IDENTITY,Vector3(x,1.159+.84,-1.2))
		q.motion = Vector3(0,0,2.5)
		q.collision_mask = 4
		var hit := state.cast_motion(q)
		checks += 1
		if hit[0] < 1.0:
			door_blockers += 1
		else:
			bad.append(["closed door sweep",x])
	# Headroom from ramp toe onto the raised landing, along its centerline.
	var clear_sweeps := 0
	for f in range(24):
		var a := float(f)/24.0
		var b := float(f+1)/24.0
		var p0 := Vector3(lerpf(-443.05,-449.3,a),0,lerpf(-1.76,-1.1,a))
		var p1 := Vector3(lerpf(-443.05,-449.3,b),0,lerpf(-1.76,-1.1,b))
		p0.y = _height(state,p0.x,p0.z,2)+.85
		p1.y = _height(state,p1.x,p1.z,2)+.85
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = capsule
		q.transform = Transform3D(Basis.IDENTITY,p0)
		q.motion = p1-p0
		q.collision_mask = 7
		var hit := state.cast_motion(q)
		checks += 1
		if hit[0] > .999:
			clear_sweeps += 1
		else:
			bad.append(["external headroom",f,hit])
	print(JSON.stringify({"checks":checks,"normal_layer_approach_clear":normal_approach_clear,"normal_layer_door_blocked":normal_door_blocked,"failures":bad.size(),"first_failures":bad.slice(0,8),"max_patch_sample_error_m":worst_exact,"max_outer_seam_m":seam_max,"max_landing_error_m":threshold_max,"door_sweeps_blocked":door_blockers,"approach_sweeps_clear":clear_sweeps,"status":"closed fixture only; never opens access"}))
	quit(0 if bad.is_empty() else 1)

func _height(state: PhysicsDirectSpaceState3D,x: float,z: float,mask: int) -> float:
	var p := Vector3(x,4,z)
	var result := state.intersect_ray(PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*5,mask))
	return result.position.y if not result.is_empty() else INF
