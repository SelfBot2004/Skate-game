extends SceneTree
## Correlate the two recorded stock collision points with real pavement faces.
## The stock ride remains the acceptance test; this does not change the rider.
const FIXTURE := preload("res://examples/breakwater_r74/BreakwaterR74N08SouthClosedQA.tscn")
const CONTACTS := [
	Vector3(-149.483215, .5244599, 209.98889),
	Vector3(-152.516663, .5244492, 209.99710),
]
const NORMALS := [
	Vector3(-.0199922, -.9996099, .0195011),
	Vector3(.0199922, -.9996099, .0195010),
]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene := FIXTURE.instantiate()
	root.add_child(scene)
	await physics_frame
	await process_frame
	var body := scene.get_node_or_null("R74Terrain/N08SouthCarriageway/Collision") as StaticBody3D
	if body == null or body.get_child_count() != 1:
		printerr("Missing unique N08 asphalt collider")
		quit(2)
		return
	var collider := body.get_child(0) as CollisionShape3D
	var shape := collider.shape as ConcavePolygonShape3D
	var faces := shape.get_faces()
	var downward := 0
	var spots: Array = [[], []]
	for i in range(0, faces.size(), 3):
		var a := collider.to_global(faces[i])
		var b := collider.to_global(faces[i+1])
		var c := collider.to_global(faces[i+2])
		var cross := (c-a).cross(b-a)
		if cross.y <= 0.: downward += 1
		if cross.length_squared() == 0.: continue
		var normal := cross.normalized()
		for j in CONTACTS.size():
			var hit: Vector3 = CONTACTS[j]
			var h := hit-normal*(hit-a).dot(normal)
			if absf(h.y-hit.y) > .001:
				continue
			# Permit 20 micrometres of representation error at triangle edges.
			if not _inside_edge(h,a,b,normal) or not _inside_edge(h,b,c,normal) or not _inside_edge(h,c,a,normal):
				continue
			spots[j].append({"index":i/3,"span_mm":1000.*(maxf(a.z,maxf(b.z,c.z))-minf(a.z,minf(b.z,c.z))),
				"normal":[normal.x,normal.y,normal.z],"normal_dot_with_recorded":normal.dot(NORMALS[j]),
				"plane_distance_mm":1000.*absf((hit-a).dot(normal))})
	var results := {"triangles":faces.size()/3,"downward_or_degenerate":downward,
		"backface_collision":shape.backface_collision,"point_face_candidates":spots}
	print("N08_CONTACT_FACES ",JSON.stringify(results))
	quit(int(faces.is_empty() or downward>0 or shape.backface_collision or spots[0].is_empty() or spots[1].is_empty()))

func _inside_edge(p:Vector3,a:Vector3,b:Vector3,n:Vector3) -> bool:
	return (p-a).cross(b-a).dot(n) >= -.000020*b.distance_to(a)
