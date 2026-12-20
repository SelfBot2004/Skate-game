extends SceneTree
## Original extracted triangles and draft in different masks; no map or release.
const QA := "res://docs/breakwater-docks/qa/"
var draft: StaticBody3D

func _initialize() -> void:
	run.call_deferred()

func mount_faces(label: String, triangles: Array, layer: int) -> StaticBody3D:
	var face_vertices := PackedVector3Array()
	for tri: Array in triangles:
		for xyz: Array in tri:
			face_vertices.append(Vector3(xyz[0], xyz[1], xyz[2]))
	var body := StaticBody3D.new()
	body.name = label
	body.collision_layer = layer
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(face_vertices)
	var child := CollisionShape3D.new()
	child.shape = shape
	body.add_child(child)
	root.add_child(body)
	return body

func has_hit(p: Vector2, channel: int) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x,1.,p.y),Vector3(p.x,-1.,p.y),channel)
	return root.world_3d.direct_space_state.intersect_ray(ray)

func read_document(file_name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(QA + file_name))

func run() -> void:
	var originals := read_document("n04-va-y04-s81-wider-source-native.json")
	var data := read_document("n04-va-y04-s81-wider-lateral.json")
	var witness := read_document("n04-va-y04-s81-end-witness.json")
	for owner: String in originals.native_triangles:
		if not originals.native_triangles[owner].is_empty():
			mount_faces(owner,originals.native_triangles[owner],1)
	var design: Dictionary = data.trials[2]
	assert(design.rim_x == -80.65)
	var tris: Array = []
	for i: int in range(design.front.size()-1):
		var a: Array = design.front[i]
		var b: Array = design.back[i]
		var c: Array = design.front[i+1]
		var d: Array = design.back[i+1]
		tris.append([a,c,b])
		tris.append([b,c,d])
	draft = mount_faces("DraftSingleOwner",tris,2)
	for _i: int in range(4):
		await physics_frame
	var sample: Dictionary = witness.voids[0]
	var p := Vector2(sample.xz[0],sample.xz[1])
	var old := has_hit(p,1)
	var replacement := has_hit(p,2)
	var owner_ok: bool = replacement.get("collider")==draft
	var delta: float = absf(replacement.position.y-sample.predicted_surface_height_m) if owner_ok else -1.
	var controls: Array = []
	var ok: bool = old.is_empty() and owner_ok and delta<0.00002
	for test: Array in [[-80.0001,222.0330,true],[-79.9975,222.0330,true],[-79.50,222.03,false],[-80.70,222.03,false]]:
		var at := Vector2(test[0],test[1])
		var h := has_hit(at,1)
		var dh := has_hit(at,2)
		ok = ok and not h.is_empty() and (not dh.is_empty())==test[2]
		controls.append([test[0],test[1],str(h.get("collider").name) if not h.is_empty() else "",not dh.is_empty()])
	print("N04_S81_NATIVE_VOID_COMPACT "+JSON.stringify({"passes":ok,"scope":"isolated_separate_masks_not_a_weld",
		"original_hit":not old.is_empty(),"draft_sole_owner":owner_ok,"draft_height_delta_m":delta,
		"draft_triangle_count":tris.size(),"controls":controls}))
	quit(0 if ok else 1)
