extends SceneTree
## Compare standalone scenes and concatenated road preview with unchanged CP22.
const BASE := "res://examples/breakwater_r74/BreakwaterR74"
const PARTS := [
	["N03P03", "p03", "P03Holds", 299.25, 309.25, 6.26],
	["E01East", "e01_east", "E01EastHolds", 154.25, 170.25, 6.26],
	["E05West", "e05_west", "E05WestHolds", 12.25, 27.75, 6.11],
]
var failed := 0
var checks := 0
var errors: Array = []
var world: Node3D
var failure_classes: Dictionary = {}
var rays := 0
var cap_rays := 0

func _initialize() -> void:
	_run.call_deferred()

func require(ok: bool, label: Variant) -> void:
	checks += 1
	if not ok:
		failed += 1
		var kind: String = str(label[1] if label is Array and label.size() > 1 and label[1] is String else "other")
		failure_classes[kind] = 1 + int(failure_classes.get(kind, 0))
		if errors.size() < 20:
			errors.append(label)

func show_scene(suffix: String) -> void:
	if world != null:
		world.free()
	world = (load(BASE + suffix + "QA.tscn") as PackedScene).instantiate()
	root.add_child(world)
	for i in 8:
		await physics_frame

func digest(data: Variant) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(var_to_bytes(data))
	return ctx.finish().hex_encode()

func snapshot() -> Dictionary:
	var locks: Dictionary = {}
	var surfaces: Dictionary = {}
	var macros := world.find_children("MacroFormationCollision", "StaticBody3D", true, false)
	require(macros.size() == 1, "exactly one macro")
	if macros.size() != 1:
		return {"locks":{}, "triangles":{}}
	for body: StaticBody3D in world.find_children("*", "StaticBody3D", true, false):
		for shape: Node in body.get_children():
			if not shape is CollisionShape3D:
				continue
			if body == macros[0]:
				var faces: PackedVector3Array = shape.shape.get_faces()
				for i in range(0, faces.size(), 3):
					var key: Array = [shape.to_global(faces[i]),shape.to_global(faces[i+1]),shape.to_global(faces[i+2])]
					surfaces[key] = 1 + int(surfaces.get(key, 0))
			else:
				var data: Dictionary = {}
				for prop: Dictionary in shape.shape.get_property_list():
					if (int(prop.usage) & PROPERTY_USAGE_STORAGE) != 0 and str(prop.name) not in ["script", "resource_path", "resource_name", "resource_local_to_scene"]:
						data[prop.name] = shape.shape.get(prop.name)
				locks[str(world.get_path_to(body))+"#"+str(shape.get_index())] = digest([body.collision_layer, body.collision_mask, shape.global_transform, shape.disabled, data])
	return {"locks": locks, "triangles": surfaces}

func cast(at: Vector3, finish: Vector3, peel: bool) -> Array:
	var space := root.world_3d.direct_space_state
	var excluded: Array[RID] = []
	var result: Array = []
	for i in (4 if peel else 1):
		var q := PhysicsRayQueryParameters3D.create(at, finish, 1, excluded)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		result.append([str(world.get_path_to(hit.collider)), hit.position, hit.normal])
		excluded.append(hit.rid)
	result.sort_custom(func(a: Array,b: Array) -> bool:
		if a[0] == b[0]: return a[1].y < b[1].y
		return a[0] < b[0])
	return result

func track_geometry(part: Array) -> Array:
	var terrain := world.get_node("R74Terrain")
	var prefix: String = part[1]
	var holds := world.get_node(part[2])
	require(holds.closed_ready, [prefix, "closed holds ready"])
	require(bool(terrain.get(prefix + "_installed")), [prefix, "native formation installed"])
	var street: Array = []
	var caps: Array = []
	var half: float = part[5]
	for i in range(-10, 1 + roundi((part[4]-part[3])*8.) + 10):
		var s: float = part[3] + float(i)*.125
		var c: Vector3 = terrain.call(prefix+"_center_at", s)
		var n: Vector2 = terrain.call(prefix+"_right_at", s)
		for u: float in [-half-.22,-half+.045,-5.3,-4.2,-3.43,-1.8,-.23,0.,.23,1.8,3.43,4.2,5.3,half-.045,half+.22]:
			var xz := Vector2(c.x,c.z) + n*u
			street.append(cast(Vector3(xz.x,c.y+2.2,xz.y),Vector3(xz.x,c.y-4.,xz.y),true))
			rays += 1
	for s: float in [part[3]+.16,part[4]-.16]:
		var c: Vector3 = terrain.call(prefix+"_center_at",s)
		var n: Vector2 = terrain.call(prefix+"_right_at",s)
		var along := Vector3(-n.y,0.,n.x)
		for u: float in [-5.5,-4.,-2.,0.,2.,4.,5.5]:
			var p := Vector3(c.x+n.x*u,float(terrain.call(prefix+"_surface_y",s,u))+.46,c.z+n.y*u)
			for direction: float in [-1.,1.]:
				var hit := cast(p+direction*along*.80,p-direction*along*.80,false)
				require(hit.size()==1 and String(hit[0][0]).begins_with(part[2]+"/"),[prefix,"cap",s,u,direction,hit])
				caps.append(hit)
				cap_rays += 1
	return [street, caps]

func same_rays(expected: Array, actual: Array, prefix: String) -> void:
	for kind in 2:
		require(expected[kind].size() == actual[kind].size(),[prefix,"number of probes",kind])
		for i in mini(expected[kind].size(),actual[kind].size()):
			var a: Array = expected[kind][i]
			var b: Array = actual[kind][i]
			require(a.size()==b.size(),[prefix,"hit count",kind,i,a,b])
			for j in mini(a.size(),b.size()):
				require(a[j][0]==b[j][0] and a[j][1].distance_to(b[j][1])<=.0001 and a[j][2].distance_to(b[j][2])<=.0005,[prefix,"hit difference",kind,i,a[j],b[j]])

func _run() -> void:
	await show_scene("N04")
	var base := snapshot()
	var wanted_triangles: Dictionary = base.triangles.duplicate()
	var wanted_locks: Dictionary = base.locks.duplicate()
	var probes: Array = []
	for part: Array in PARTS:
		await show_scene(part[0] + "Recovered")
		probes.append(track_geometry(part))
		var each := snapshot()
		for key: String in base.locks:
			require(each.locks.get(key)==base.locks[key],[part[0],"changed old shape",key])
		for key: String in each.locks:
			if base.locks.has(key):
				continue
			require(not wanted_locks.has(key),[part[0],"duplicate added shape",key])
			wanted_locks[key] = each.locks[key]
		for key: Array in base.triangles:
			var delta: int = int(each.triangles.get(key,0))-int(base.triangles[key])
			if delta != 0:
				wanted_triangles[key] = int(wanted_triangles.get(key,0))+delta
		for key: Array in each.triangles:
			if not base.triangles.has(key):
				wanted_triangles[key] = int(wanted_triangles.get(key,0))+int(each.triangles[key])
	await show_scene("RecoveredThree")
	for i in PARTS.size():
		same_rays(probes[i],track_geometry(PARTS[i]),PARTS[i][0])
	var after := snapshot()
	require(after.locks.size()==wanted_locks.size(),["combined shape count",after.locks.size(),wanted_locks.size()])
	for key: String in wanted_locks:
		require(after.locks.get(key)==wanted_locks[key],["combined changed shape",key])
	var expected_triangle_count := 0
	for key: Array in wanted_triangles:
		var expected: int = wanted_triangles[key]
		if expected > 0:
			expected_triangle_count+=1
		require(expected>=0 and int(after.triangles.get(key,0))==expected,["non-additive terrain triangle",key,expected,after.triangles.get(key,0)])
	require(expected_triangle_count == after.triangles.size(),["non-additive triangle count",expected_triangle_count,after.triangles.size()])
	print(JSON.stringify({"checks":checks,"fail":failed,"first":errors,"failure_classes":failure_classes,"floor_columns":rays,"cap_ray_calls":cap_rays,"unchanged_cp22_shapes":base.locks.size(),"all_shapes":after.locks.size(),"exact_macro_unique_triangles":after.triangles.size()}))
	quit(int(failed>0))
