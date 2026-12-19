extends SceneTree
var errors: Array[String] = []
var checks := 0
var road_hits := 0
var max_road_error_m := 0.0
var max_side_boundary_difference_m := 0.0
var max_end_boundary_difference_m := 0.0
var max_outer_boundary_difference_m := 0.0
var space: PhysicsDirectSpaceState3D
var road: Node3D
var terrain: Node3D

func _initialize() -> void:
	call_deferred("run")

func ok(test: bool, label: String) -> void:
	checks += 1
	if not test:
		errors.append(label)

func get_y(s: float, u: float, mask: int) -> float:
	var p: Vector3 = road.sample_position(s,u,0)
	var ret := space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*10,p-Vector3.UP*10,mask))
	return INF if ret.is_empty() else ret.position.y

func assign_layer(branch: Node, layer: int) -> void:
	if branch is StaticBody3D:
		branch.collision_layer = layer
	for child in branch.get_children():
		assign_layer(child,layer)

func run() -> void:
	var project = load("res://examples/breakwater_r74/terrain/E01TieInQA.tscn").instantiate()
	root.add_child(project)
	road = project.get_node("Street")
	terrain = project.get_node("Terrain")
	ok(terrain.tie_generated,"scene actually enabled tie-in")
	if not terrain.tie_generated:
		print(errors)
		quit(1)
		return
	# Layers only split in this test; combined probes use all the actual bodies.
	assign_layer(road,2)
	assign_layer(terrain.get_node("E01VergeFeatherCollision"),4)
	space = root.world_3d.direct_space_state
	for i in 4:
		await physics_frame
	var a: float = terrain.a
	var b: float = terrain.b
	var w: float = terrain.width_half
	var f: float = terrain.feather_m
	var eps := 0.002
	# Full width sweep including 1mm inside both kerbs and all the way to both end caps.
	for i in range(124):
		var s := lerpf(a+0.001,b-0.001,float(i)/123.0)
		for j in range(39):
			var u := lerpf(-road.half_width+0.001,road.half_width-0.001,float(j)/38.0)
			var height := get_y(s,u,7)
			var error := absf(height-road.road_height(s,u))
			max_road_error_m = maxf(max_road_error_m,error)
			ok(error < 0.002,"road height mismatch at %.4f,%.4f: %s" % [s,u,str(error)])
			road_hits += int(error < 0.002)
			ok(is_inf(get_y(s,u,5)),"foreign road overlap at %.4f,%.4f" % [s,u])
		for side in [-1.0,1.0]:
			var road_h := get_y(s,side*(w-eps),2)
			var inner_feather := get_y(s,side*(w+eps),4)
			var outer_feather := get_y(s,side*(w+f-eps),4)
			var macro := get_y(s,side*(w+f+eps),1)
			var side_error := absf(road_h-inner_feather)
			var outer_error := absf(outer_feather-macro)
			max_side_boundary_difference_m = maxf(max_side_boundary_difference_m,side_error)
			max_outer_boundary_difference_m = maxf(max_outer_boundary_difference_m,outer_error)
			ok(side_error < 0.002,"inside side boundary mismatch")
			ok(outer_error < 0.002,"outside side boundary mismatch")
			ok(is_inf(get_y(s,side*(w+eps),1)) and is_inf(get_y(s,side*(w+f+eps),4)),
				"parallel side overlap")
			ok(is_inf(get_y(s,side*(w-eps),5)),"parallel edge overlap in outer footway")
	for j in range(83):
		var u := lerpf(-w+0.001,w-0.001,float(j)/82.0)
		for side in [-1.0,1.0]:
			var s: float = a if side < 0 else b
			var road_h := get_y(s-side*eps,u,2)
			var inner_feather := get_y(s+side*eps,u,4)
			var outer_feather := get_y(s+side*(f-eps),u,4)
			var macro := get_y(s+side*(f+eps),u,1)
			var end_error := absf(road_h-inner_feather)
			var outer_error := absf(outer_feather-macro)
			max_end_boundary_difference_m = maxf(max_end_boundary_difference_m,end_error)
			max_outer_boundary_difference_m = maxf(max_outer_boundary_difference_m,outer_error)
			ok(end_error < 0.003,"inside cap boundary mismatch %.5f,%.5f: %s" % [s,u,str(end_error)])
			ok(outer_error < 0.002,"outside cap boundary mismatch")
			ok(is_inf(get_y(s+side*eps,u,1)) and is_inf(get_y(s+side*(f+eps),u,4)),
				"cap boundary overlap")
	# All four corners of the oriented block remain continuously covered by the miter ring.
	for side_s in [-1.0,1.0]:
		for side_u in [-1.0,1.0]:
			for v in [0.1,0.33,0.67,0.9]:
				var s: float = (a if side_s < 0 else b) + side_s*f*v
				var u: float = side_u*(w+f*v)
				for offset in [-0.005,0.005]:
					ok(not is_inf(get_y(s,u+offset,4)) and is_inf(get_y(s,u+offset,3)),"miter overlap or gap")
	for p in [Vector2(-195,190),Vector2(-465,200),Vector2(0,220)]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,10,p.y),Vector3(p.x,-10,p.y),7))
		ok(hit.is_empty(),"hero cuts/basin open after adding street")
	print(JSON.stringify({"checks":checks,"failures":errors.size(),"first_errors":errors.slice(0,10),"road_hits":road_hits,
		"max_road_error_m":max_road_error_m,"max_side_boundary_difference_m":max_side_boundary_difference_m,
		"max_end_boundary_difference_m":max_end_boundary_difference_m,"max_outer_boundary_difference_m":max_outer_boundary_difference_m,
		"stats":terrain.stats}))
	quit(0 if errors.is_empty() else 1)
