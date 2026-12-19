extends SceneTree

const Art := preload("res://examples/breakwater_r74/bend_art/K316BendGuardArt.tscn")
var checks := 0
var failures: Array[String] = []
var marker := "fixture"
class BendFixture:
	extends Node3D
	var bend_length_m := 24.7857
	func bend_center_at(s: float) -> Vector3:
		return Vector3(-230.+s*.76,.81,168.-s*.573)

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		failures.append(reason)

func guard(scene: Node3D, tag: String, at: Vector3, size: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.name = "QA_" + tag
	body.position = at
	body.rotation.y = yaw
	var s := CollisionShape3D.new()
	s.shape = BoxShape3D.new()
	s.shape.size = size
	body.add_child(s)
	scene.add_child(body)
	body.add_to_group(tag)

func layout() -> Node3D:
	var scene := Node3D.new()
	var profile := BendFixture.new()
	profile.name = "R74Terrain"
	scene.add_child(profile)
	guard(scene,"k316_bend_terminal_guard",Vector3(-211.3,2.0,153.8),Vector3(5.05,2.4,.18),.785)
	guard(scene,"k316_bend_bowl_guard",Vector3(-226.22,2.0,166.26),Vector3(1.08,2.46,.17),PI*.5)
	guard(scene,"k316_bend_bowl_guard",Vector3(-218.5,2.0,165.65),Vector3(15.2,2.46,.17),.0)
	return scene

func surface_counts(scene: Node3D) -> Array[int]:
	return [scene.find_children("*","CollisionObject3D",true,false).size(),scene.find_children("*","CollisionShape3D",true,false).size()]

func native_trace(site: Node3D, bodies: Array[CollisionShape3D]) -> Array:
	var hits: Array = []
	var physics := site.get_world_3d().direct_space_state
	for node in bodies:
		var s := node.shape as BoxShape3D
		if s == null: continue
		for i in range(21):
			for j in range(5):
				var at := Vector3(s.size.x*lerpf(-.47,.47,float(i)/20.),s.size.y*lerpf(-.41,.41,float(j)/4.),0.)
				var a := node.to_global(at+Vector3.BACK*(s.size.z*.5+.20))
				var b := node.to_global(at-Vector3.BACK*(s.size.z*.5+.20))
				for from_to in [[a,b],[b,a]]:
					var hit := physics.intersect_ray(PhysicsRayQueryParameters3D.create(from_to[0],from_to[1],1))
					hits.append([str(hit.collider.get_path()),hit.position] if not hit.is_empty() else [])
	return hits

func run() -> void:
	var arg := OS.get_cmdline_user_args()
	var site: Node3D
	if arg.is_empty(): site = layout()
	else:
		marker = arg[0]
		site = (load(marker) as PackedScene).instantiate()
	root.add_child(site)
	for i in 3: await physics_frame
	var view := site.get_node_or_null("K316BendGuardArt")
	if view:
		site.remove_child(view)
		view.queue_free()
		for i in 2: await physics_frame
	var tested: Array[CollisionShape3D] = []
	for tag in ["k316_bend_terminal_guard","k316_bend_bowl_guard"]:
		for body in get_nodes_in_group(tag):
			if not site.is_ancestor_of(body): continue
			for item in body.get_children():
				if item is CollisionShape3D and item.shape is BoxShape3D: tested.append(item)
	check(tested.size()>=2,"both terminal and bowl real blockers supplied")
	var before := surface_counts(site)
	var baseline := native_trace(site,tested)
	check(baseline.any(func(hit):return not hit.is_empty()),"actual physical guard ray intersections")
	var view2 := Art.instantiate()
	site.add_child(view2)
	for i in 3: await physics_frame
	check(view2.installed and view2.return_count>=1 and view2.terminal_count>=1,"original dressing installed on both guard types")
	check(baseline==native_trace(site,tested),"exact A/B confirmation of native guard ray list")
	check(surface_counts(site)==before,"terrain and collider counts unchanged")
	var margin := INF
	var mesh_qty := 0
	var label_qty := 0
	for m: Node3D in view2.get_children():
		var p: NodePath = m.get_meta("physical_shape_path")
		var s := view2.get_node(p) as CollisionShape3D
		check(s!=null,"protected mesh has named blocker")
		if s == null: continue
		var box := s.shape as BoxShape3D
		for n: VisualInstance3D in m.get_children():
			if n is Label3D: label_qty += 1
			if n is MeshInstance3D: mesh_qty += 1
			var geometry := n.get_aabb()
			for i in 8:
				var at := s.to_local(n.to_global(geometry.get_endpoint(i)))
				var d := box.size*.5-at.abs()
				margin = minf(margin,minf(d.x,minf(d.y,d.z)))
				check(d.x>=-.0002 and d.y>=-.0002 and d.z>=-.0002,"screen hardware exceeds native blocker: %s %s"%[n.name,str(d)])
	check(label_qty==1,"exactly one shared-path speed label, no duplicate closure sign")
	print(JSON.stringify({"scene":marker,"checks":checks,"failure_count":failures.size(),"first_failures":failures.slice(0,6),"identical_native_guard_probes":baseline.size(),"mounts":view2.mount_count,"model_parts":mesh_qty,"labels":label_qty,"blocker_min_margin_mm":margin*1000.0}))
	quit(0 if failures.is_empty() else 1)
