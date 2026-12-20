extends SceneTree
## Literal native deck seams only. No macro cut, protected cap test or gameplay.
const LEFT_X := -252.363006591796875
const RIGHT_X := -248.75
var checks := 0
var errors: Array = []
var residual := 0.

func _initialize() -> void: run.call_deferred()
func ck(ok: bool, label: Variant) -> void:
	checks+=1
	if not ok: errors.append(label)

func read_env(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment(name)))

func v(p: Array) -> Vector3: return Vector3(p[0],p[1],p[2])

func body(name_: String, triangles: Array, offset: int) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name=name_
	b.collision_mask=0
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	var packed := PackedVector3Array()
	for t: Array in triangles:
		for i in range(offset,offset+3): packed.append(v(t[i]))
	shape.set_faces(packed)
	cs.shape=shape
	b.add_child(cs)
	root.add_child(b)
	return b

func expected_y(q: Vector2, tris: Array) -> float:
	for t: Array in tris:
		var a := v(t[0])
		var b := v(t[1])
		var c := v(t[2])
		var u := Vector2(b.x-a.x,b.z-a.z)
		var w := Vector2(c.x-a.x,c.z-a.z)
		var p := q-Vector2(a.x,a.z)
		var det := u.cross(w)
		var i := p.cross(w)/det
		var j := u.cross(p)/det
		if minf(i,j)>=-.00001 and i+j<=1.00001:
			return a.y+(b.y-a.y)*i+(c.y-a.y)*j
	return INF

func native_ray(space: PhysicsDirectSpaceState3D, x: float, z: float) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x,1.6,z),Vector3(x,.65,z),1)
	q.hit_back_faces=false
	return space.intersect_ray(q)

func run() -> void:
	var basin := read_env("K702_BASIN")
	var corridor := read_env("K702_CORRIDOR")
	var renderless := read_env("K702_ZIPPER")
	var tris: Array = renderless.vertices_xyz
	var l := body("SourceBasinPavement",basin.source_parts_local.K702BasinPromenadePavement.faces_world_xyz,1)
	var r := body("SourceCorridorPavement",corridor.local_owner.faces_world_xyz,1)
	var link := body("DeckZipper",tris,0)
	for i in 4: await physics_frame
	var space := root.world_3d.direct_space_state
	ck(tris.size()==156,"literal candidate face count")
	for i in 32:
		var x := lerpf(LEFT_X,RIGHT_X,(float(i)+.31)/32.)
		for z: float in [340.28,340.58,341.04,341.52,342.05,342.31,342.88,343.43,343.71]:
			var h := native_ray(space,x,z)
			var y := expected_y(Vector2(x,z),tris)
			var e := absf(h.position.y-y) if not h.is_empty() else INF
			ck(not h.is_empty() and h.collider==link and e<.00001 and h.normal.y>.998,["continuous packed deck",x,z,e])
			if is_finite(e): residual=maxf(residual,e)
	for edge: float in [LEFT_X,RIGHT_X]:
		for z: float in [340.28,340.58,341.04,341.52,342.05,342.31,342.88,343.43,343.71]:
			var a := native_ray(space,edge-.002,z)
			var b := native_ray(space,edge+.002,z)
			var expected_a := l if edge==LEFT_X else link
			var expected_b := link if edge==LEFT_X else r
			ck(not a.is_empty() and not b.is_empty() and a.collider==expected_a and b.collider==expected_b
				and absf(a.position.y-b.position.y)<.00015,["both physical seam sides",edge,z])
	print("K702_COMPACT_ZIPPER ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"first_failures":errors.slice(0,12),
		"physical_face_count":tris.size(),"deck_samples":288,"paired_seam_rays":36,"max_deck_error_m":residual,
		"scope":"compact sourced collision only; original host barriers and terrain not mounted"}))
	quit(int(not errors.is_empty()))
