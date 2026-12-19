extends SceneTree
## Cross-lane geometry regression for the opt-in asset pass; not a device benchmark.
const BASE := "res://examples/breakwater_r74/BreakwaterR74RecoveredThreeQA.tscn"
const EAST_BASE := "res://examples/breakwater_r74/BreakwaterR74E02WstJoinTrialQA.tscn"
const PASS := "res://examples/breakwater_r74/BreakwaterR74PremadeAssetPassQA.tscn"
const DATA := "res://docs/breakwater-docks/R7.1/"
const LANES := ["PremadeFreight","PremadeWaterfront","PremadeGate","PremadeService","PremadeSkate","PremadeViewing"]
var checks := 0
var errors: Array = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: Variant) -> void:
	checks += 1
	if not ok:
		errors.append(label)

func json_file(which: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA+which))
	return data if data is Dictionary else {}

func probes() -> Dictionary:
	var widths := {}
	var profile := json_file("Breakwater_Docks_R7_1_Terrain_and_Levels.json")
	var traffic := json_file("R7_2_Traffic_and_Detail_Register.json")
	for row: Dictionary in traffic.get("roads",[]):
		widths[row.road] = float(row.width_m)
	var roads := PackedVector2Array()
	for r: Dictionary in profile.get("road_profiles",[]):
		var stations: Array = r.stations_m_x_z_y
		var w: float = widths.get(r.id,6.)*.5
		for i: int in range(1,stations.size()):
			var a := Vector2(stations[i-1][1],stations[i-1][2])
			var b := Vector2(stations[i][1],stations[i][2])
			var f := (b-a).normalized()
			var n := Vector2(-f.y,f.x)
			var count := maxi(1,ceili(a.distance_to(b)/2.))
			for j: int in range(count):
				var p := a.lerp(b,(float(j)+.5)/count)
				for lateral: float in [-w-.55,-w*.78,0.,w*.78,w+.55]:
					roads.append(p+n*lateral)
	var walks := PackedVector2Array()
	for row: Dictionary in traffic.get("physical_crossing_candidates",[]):
		for line: Array in row.ends:
			if line.size()!=2:
				continue
			var a := Vector2(line[0][0],line[0][1])
			var b := Vector2(line[1][0],line[1][1])
			for j: int in range(9):
				walks.append(a.lerp(b,float(j)/8.))
	for junction: Dictionary in traffic.get("junctions",[]):
		var xz := Vector2(junction.point_xz[0],junction.point_xz[1])
		for x: float in [-3.,0.,3.]:
			for z: float in [-3.,0.,3.]:
				walks.append(xz+Vector2(x,z))
	return {"roads":roads,"reserved_access":walks}

func stable_path(scene: Node, target: Node) -> String:
	var parts := PackedStringArray()
	while target!=scene and target!=null:
		var label := str(target.name)
		if label.begins_with("@"):
			label = target.get_class()+"#"+str(target.get_index())
		parts.insert(0,label)
		target = target.get_parent()
	return "/".join(parts)

func cast_columns(scene: Node3D, grid: Dictionary) -> Dictionary:
	var result := {}
	var world := scene.get_world_3d().direct_space_state
	for key: String in grid:
		var hits: Array = []
		for p: Vector2 in grid[key]:
			var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x,18.,p.y),Vector3(p.x,-8.,p.y),1)
			var hit := world.intersect_ray(ray)
			hits.append([] if hit.is_empty() else [stable_path(scene,hit.collider),hit.position.y])
		result[key] = hits
	return result

func geometry(scene: Node3D) -> Dictionary:
	var shapes := {}
	for shape: CollisionShape3D in scene.find_children("*","CollisionShape3D",true,false):
		if not shape.get_parent() is StaticBody3D or shape.shape==null:
			continue
		var collider: StaticBody3D = shape.get_parent()
		var payload: Variant
		var model := shape.shape
		if model is ConcavePolygonShape3D:
			payload = model.get_faces()
		elif model is ConvexPolygonShape3D:
			payload = model.points
		elif model is BoxShape3D:
			payload = model.size
		elif model is CapsuleShape3D or model is CylinderShape3D:
			payload = [model.radius,model.height]
		elif model is SphereShape3D:
			payload = model.radius
		elif model is WorldBoundaryShape3D:
			payload = model.plane
		var digest := HashingContext.new()
		digest.start(HashingContext.HASH_SHA256)
		digest.update(var_to_bytes(payload))
		shapes[stable_path(scene,shape)]=[shape.global_transform,collider.collision_layer,shape.disabled,model.get_class(),digest.finish()]
	return shapes

func _valid_scene(path: String) -> bool:
	return (path.begins_with("res://examples/breakwater_r74/")
		and path.ends_with(".tscn") and ".." not in path and ResourceLoader.exists(path,"PackedScene"))

func run() -> void:
	var paths := OS.get_cmdline_user_args()
	# Pass the standalone E02 dressing scene path to audit against the
	# existing E02 realignment rather than overlaying a second terrain.
	var candidate := ""
	var baseline := ""
	var mounts := PackedStringArray()
	var visual_mounts := PackedStringArray()
	for value: String in paths:
		if value.begins_with("--against="):
			baseline=value.trim_prefix("--against=")
		elif value.begins_with("--visual-mount="):
			var name := value.trim_prefix("--visual-mount=")
			visual_mounts.append(name)
			mounts.append(name)
		elif value.begins_with("--mount="):
			mounts.append(value.trim_prefix("--mount="))
		elif value.begins_with("res://"):
			candidate = value
	if baseline.is_empty() != mounts.is_empty() or (not baseline.is_empty() and candidate.is_empty()):
		push_error("Batch usage: scene.tscn --against=baseline.tscn --mount=DirectChild repeated")
		quit(2)
		return
	var declared := {}
	for name: String in mounts:
		if not name.is_valid_identifier() or declared.has(name):
			push_error("Invalid or repeated preview mount: "+name)
			quit(2)
			return
		declared[name] = true
	var custom := not baseline.is_empty()
	var east_only := not candidate.is_empty() and not custom
	var names: Array = Array(mounts) if custom else ["EastRoadFurniture"] if east_only else LANES
	if not custom:
		baseline=EAST_BASE if east_only else BASE
		candidate=candidate if east_only else PASS
	if not _valid_scene(baseline) or not _valid_scene(candidate):
		push_error("Only defined Breakwater test scenes may be checked")
		quit(2)
		return
	var grid := probes()
	check(grid.roads.size()>4000 and grid.reserved_access.size()>400,"registered road and access coverage")
	var old := load(baseline).instantiate() as Node3D
	root.add_child(old)
	for i in range(8):
		await physics_frame
	var original := geometry(old)
	var old_floor := cast_columns(old,grid)
	# Read the actual assembly's direct children without adding a second
	# world. Transfer them to the already-generated host at the transforms
	# declared in the preview. This also makes the before/after exact.
	var layout := load(candidate).instantiate() as Node3D
	var added: Node3D
	if "--fresh" in paths:
		old.free()
		root.add_child(layout)
		added = layout
	else:
		for key: String in names:
			var child := layout.get_node_or_null(key) as Node3D
			check(child!=null and child.get_parent()==layout,["official scene direct mount",key])
			if child==null or child.get_parent()!=layout:
				continue
			child.owner = null
			layout.remove_child(child)
			old.add_child(child)
		layout.free()
		added = old
	for i in range(8):
		await physics_frame
	check(added.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one terrain floor")
	var current := geometry(added)
	for key: String in original:
		check(current.get(key)!=null and current[key]==original[key],["original collider changed",key])
	var current_floor := cast_columns(added,grid)
	var max_delta := 0.
	for key: String in old_floor:
		for i: int in range(old_floor[key].size()):
			var a: Array = old_floor[key][i]
			var b: Array = current_floor[key][i]
			var d := absf(float(a[1])-float(b[1])) if a.size()==2 and b.size()==2 else 0.
			max_delta = maxf(max_delta,d)
			check(a.size()==b.size() and (a.is_empty() or (a[0]==b[0] and d<=.00020)),["protected floor",key,i,grid[key][i],a,b])
	var results := {}
	for key: String in names:
		var lane := added.get_node_or_null(key)
		check(lane!=null,["missing lane",key])
		if lane==null:
			continue
		var meshes := 0
		for mesh: MeshInstance3D in lane.find_children("*","MeshInstance3D",true,false):
			if mesh.mesh and mesh.is_visible_in_tree():
				meshes+=1
		var bodies := 0
		for path: String in current:
			if path.begins_with(key+"/") and not current[path][2]:
				bodies+=1
		# Noninteractive fittings and contextual lighting are intentionally
		# visual-only. Require both visual geometry and no surprising colliders.
		var expected := bodies==0 if visual_mounts.has(key) else bodies>0
		check(meshes>0 and expected,["nonempty native lane",key,meshes,bodies])
		results[key]={"visible_mesh_instances":meshes,"active_collision_shapes":bodies}
	print("PREMADE_ASSET_PASS ",JSON.stringify({"assertions":checks,"failure_count":errors.size(),"failures":errors.slice(0,25),
		"lanes":results,"retained_collision_shapes":original.size(),"new_collision_shapes":current.size()-original.size(),
		"road_probe_columns":grid.roads.size(),"reserved_access_probe_columns":grid.reserved_access.size(),"max_floor_drift_mm":max_delta*1000.}))
	quit(int(not errors.is_empty()))
