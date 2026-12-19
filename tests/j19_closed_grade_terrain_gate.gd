extends SceneTree
const PREVIEW := preload("res://examples/breakwater_r74/j19_shared/BreakwaterJ19ClosedGradeQA.tscn")
const BASELINE := preload("res://examples/breakwater_r74/road_batch/BreakwaterR74HeavyRoadBatchQA.tscn")
var checks := 0
var errors: Array[String] = []

func _initialize() -> void: run.call_deferred()
func ck(ok: bool,label: String) -> void:
	checks+=1
	if not ok: errors.append(label)

func stable_path(scene: Node, target: Node) -> String:
	var parts := PackedStringArray()
	while target!=scene and target!=null:
		var label := str(target.name)
		if label.begins_with("@"):
			label = target.get_class()+"#"+str(target.get_index())
		parts.insert(0,label)
		target = target.get_parent()
	return "/".join(parts)

func ground(root_node: Node3D, world: PhysicsDirectSpaceState3D, p: Vector2) -> Array:
	var h := world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,8.,p.y),Vector3(p.x,-3.,p.y),1))
	return [] if h.is_empty() else [stable_path(root_node,h.collider),h.position.y]

func native_stats(b: Node3D) -> Dictionary:
	var body_paths := {}
	for body: StaticBody3D in b.find_children("*","StaticBody3D",true,false):
		var shapes := []
		for shape: CollisionShape3D in body.find_children("*","CollisionShape3D",false,false):
			var s: Shape3D = shape.shape
			if s is ConcavePolygonShape3D:
				var faces: PackedVector3Array = s.get_faces()
				shapes.append([s.get_class(),faces.size(),faces.to_byte_array().hex_encode().sha256_text()])
			elif s is BoxShape3D: shapes.append([s.get_class(),s.size])
			elif s is CylinderShape3D: shapes.append([s.get_class(),s.radius,s.height])
			else: shapes.append([s.get_class()])
		# Anonymous prop-body runtime ordinals differ between instantiations.
		# Use the existing QA convention: parent path and generated child index.
		body_paths[stable_path(b,body)] = [body.global_transform,shapes,body.collision_layer]
	return body_paths

func run() -> void:
	var surface_sha := FileAccess.get_sha256("res://examples/breakwater_r74/j19_shared/j19-surface.json")
	var shape := PREVIEW.instantiate() as Node3D
	root.add_child(shape)
	for i in 12: await physics_frame
	var terrain := shape.get_node("R74Terrain")
	if terrain.j19_ready != true:
		print("J19_TERRAIN_GATE "+JSON.stringify({"errors":[terrain.j19_reason],"checks":0}))
		quit(1)
		return
	var world := shape.get_world_3d().direct_space_state
	var ring: PackedVector2Array = terrain.j19_formation_xz
	var controls: Array[Vector2] = []
	for z in range(66,93):
		for x in range(-118,-89):
			var p:=Vector2(x+.19,z+.37)
			if Geometry2D.is_point_in_polygon(p,ring): continue
			var d:=INF
			for i in ring.size():
				d=minf(d,Geometry2D.get_closest_point_to_segment(p,ring[i],ring[(i+1)%ring.size()]).distance_to(p))
			if d>.60: controls.append(p)
	for name: String in terrain.j19_portals:
		var port: Dictionary = terrain.j19_portals[name]
		var old := Vector2(port.xz[0],port.xz[1])
		var axis := Vector2(port.native_right_xz[0],port.native_right_xz[1])
		for u: float in [-5.,-3.5,-2.,0.,2.,3.5,5.]:
			controls.append(old+u*axis)
	var after_cols: Array = []
	for p in controls: after_cols.append(ground(shape,world,p))
	var after_stats := native_stats(shape)
	var old_road_count: int = terrain.road_rows.size()
	var projected_area: float = terrain.j19_projection_m2
	var cap := shape.get_node("J19PadHolds")
	ck(cap.closed_ready,"Three local J19 safety barriers")
	var caps: Array[RID] = []
	for n: StaticBody3D in cap.find_children("*","StaticBody3D",true,false): caps.append(n.get_rid())
	ck(caps.size()==3,"One barrier each reserved arm")
	var passed := 0
	var macro_misses := 0
	var raw_collider_miss_counts := {}
	var worst_residual := 0.
	for name: String in terrain.j19_region_names:
		var n := terrain.get_node(name+"/Collision") as StaticBody3D
		var floor_shape := n.get_child(0).shape as ConcavePolygonShape3D
		var arr := floor_shape.get_faces()
		ck(arr.size()>3,"Native region supplies valid faces: "+name)
		for i in range(0,arr.size(),3):
			var a := arr[i]
			var b := arr[i+1]
			var c := arr[i+2]
			if absf((b-a).cross(c-a).y)<.00008: continue
			# Relative points away from exact edges; real ray is not simply a vertex-readback.
			var mid := a*.26+b*.33+c*.41
			var h := world.intersect_ray(PhysicsRayQueryParameters3D.create(mid+Vector3.UP*.90,mid-Vector3.UP*1.8,1,caps))
			var valid: bool = not h.is_empty() and h.collider==n
			ck(valid,"Exact region floor "+name+" at "+str(mid))
			if not valid:
				var label := "NO_HIT" if h.is_empty() else str(shape.get_path_to(h.collider))
				raw_collider_miss_counts[label]=int(raw_collider_miss_counts.get(label,0))+1
			if not h.is_empty():
				var residual := absf(h.position.y-mid.y)
				worst_residual = maxf(worst_residual,residual)
				ck(residual<.001,"Survey triangle residual "+name+" at "+str(mid))
			var excludes := caps.duplicate()
			excludes.append(n.get_rid())
			var under := world.intersect_ray(PhysicsRayQueryParameters3D.create(mid+Vector3.UP*.9,mid-Vector3.UP*1.8,1,excludes))
			var clear := under.is_empty()
			ck(clear,"One support plane under native J19 at "+str(mid))
			if clear: macro_misses+=1
			elif not under.is_empty():
				var owner_key := "UNDER "+str(shape.get_path_to(under.collider))
				raw_collider_miss_counts[owner_key]=int(raw_collider_miss_counts.get(owner_key,0))+1
			passed+=1
	shape.queue_free()
	await process_frame
	await physics_frame
	var base := BASELINE.instantiate() as Node3D
	root.add_child(base)
	for i in 12: await physics_frame
	var base_world := base.get_world_3d().direct_space_state
	var base_stats := native_stats(base)
	var inherited := 0
	var max_control_shift := 0.
	for i in controls.size():
		var h := ground(base,base_world,controls[i])
		ck(h.size()==2 and after_cols[i].size()==2,"Live before/after control floor")
		if h.size()!=2 or after_cols[i].size()!=2: continue
		var d := absf(float(h[1])-float(after_cols[i][1]))
		ck(h[0]==after_cols[i][0] and d<.001,"Pre-existing protection floor "+str(controls[i]))
		max_control_shift=maxf(max_control_shift,d)
	for path: String in base_stats:
		if path.ends_with("/MacroFormationCollision"): continue
		ck(after_stats.get(path)==base_stats[path],"Original physics shape unchanged "+path)
		inherited+=1
	var report := {
		"checks":checks,"errors":errors,"inherited_nonmacro_bodies":inherited,
		"surface_sha256":surface_sha,
		"previous_batch_span_count":old_road_count,"native_region_rays":passed,
		"no_duplicate_floor_columns":macro_misses,"three_new_caps":caps.size(),
		"unchanged_protected_control_columns":controls.size(),"max_native_control_shift_m":max_control_shift,
		"max_region_height_residual_m":worst_residual,"formation_projected_m2":projected_area,
		"unexpected_owners":raw_collider_miss_counts,
	}
	print("J19_TERRAIN_GATE "+JSON.stringify(report))
	quit(0 if errors.is_empty() else 1)
