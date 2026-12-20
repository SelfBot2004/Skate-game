extends SceneTree

var report: Dictionary = {"floor_baseline":0,"floor_prospective":0,"separated_observers":0,"exact_stem_join":0,"exact_guarded_lip":0,"wall_rays":0,"wall_capsule_sweeps":0,"rider_axis_clear":0,"retained_original_exact":0,"retained_original_y_max_mm":0.0,"failures":[]}
var world: Node3D

func _initialize() -> void:
	run.call_deferred()

func vec(p: Array) -> Vector3:
	return Vector3(p[0],p[1],p[2])

func body(id: String, rows: Array, layer: int, solid_two_sides := false) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = id
	b.collision_layer = layer
	b.collision_mask = 0
	var faces := PackedVector3Array()
	for f: Array in rows:
		var a := vec(f[0])
		var c := vec(f[1])
		var d := vec(f[2])
		if layer != 1 and layer != 16: check((c-a).cross(d-a).length_squared()>1.e-8, "active cutoff "+id)
		if not solid_two_sides and (d-a).cross(c-a).y < 0.0:
			faces.append_array([a,d,c])
		else:
			faces.append_array([a,c,d])
	var polygon := ConcavePolygonShape3D.new()
	polygon.set_faces(faces)
	polygon.backface_collision = solid_two_sides
	var collider := CollisionShape3D.new()
	collider.shape = polygon
	b.add_child(collider)
	world.add_child(b)
	return b

func check(condition: bool, label: String) -> void:
	if not condition:
		report.failures.append(label)

func ray(a: Vector3,b: Vector3,mask: int) -> Dictionary:
	var p := PhysicsRayQueryParameters3D.create(a,b,mask)
	p.hit_back_faces = mask==8
	return world.get_world_3d().direct_space_state.intersect_ray(p)

func sweep(a: Vector3,b: Vector3,radius := .008,height := .018) -> bool:
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = height
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = capsule
	q.transform = Transform3D(Basis.IDENTITY,a)
	q.motion = b-a
	q.collision_mask = 8
	var space := world.get_world_3d().direct_space_state
	var travel := space.cast_motion(q)
	return travel.size()==2 and travel[0] < 1.0

func cast_floor(xz: Array,mask: int) -> Dictionary:
	return ray(Vector3(xz[0],2.,xz[1]),Vector3(xz[0],.5,xz[1]),mask)

func run() -> void:
	var p: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("W402_WIDE_FIXTURE")))
	world=Node3D.new()
	root.add_child(world)
	var old: Array=[]
	var unaffected: Array=[]
	for f: Dictionary in p.native.baseline_macro_native_faces:
		old.append(f.xyz)
		if int(f.native_face_index) not in [19074,19075,19678,19679,19680,19681,19682]:
			unaffected.append(f.xyz)
	body("Original",old,16)
	body("Untouched",unaffected,1)
	body("WideTerrain",p.candidate.retained_terrain_xyz,2)
	body("Mouth",p.mouth.candidate_faces,4)
	var walls: Array=[]
	for f: Dictionary in p.candidate.wall_xyz:
		walls.append(f.xyz)
	body("ReturnKerbs",walls,8,true)
	for i in 3: await physics_frame
	for witness: Dictionary in p.observer:
		var xz: Array=witness.xz
		var baseline := cast_floor(xz,16)
		if witness.has("old_y"):
			check(not baseline.is_empty(), "original witness %s" % [xz])
			if not baseline.is_empty():
				check(absf(baseline.position.y-witness.old_y)<.000002,"actual old height replay %s"%[xz])
				report.floor_baseline+=1
		else:
			report.separated_observers+=1
		if witness.expected in ["EXACT_STEM_SEAM","EXACT_GUARDED_LIP"]:
			var lo := cast_floor(xz,2)
			var hi := cast_floor(xz,4)
			check(not lo.is_empty() and not hi.is_empty(),"shared boundary support %s"%[xz])
			if witness.expected=="EXACT_STEM_SEAM":
				if not lo.is_empty() and not hi.is_empty(): check(absf(lo.position.y-hi.position.y)<.000002,"shared same-height stem %s"%[xz])
				report.exact_stem_join+=1
			else:
				if not lo.is_empty() and not hi.is_empty(): check(hi.position.y>=lo.position.y,"guarded lip rise %s"%[xz])
				report.exact_guarded_lip+=1
			continue
		check(witness.expected!="EDGE_AMBIGUOUS","unclassified archived witness %s"%[xz])
		var f := cast_floor(xz,1|2|4)
		var owner: String=String(f.collider.name) if not f.is_empty() else ""
		check(owner==witness.expected,"candidate roof owner %s expected %s got %s"%[xz,witness.expected,owner])
		var count:=0
		for mask: int in [1,2,4]:
			if not cast_floor(xz,mask).is_empty():count+=1
		check(count==1,"duplicate candidate roof %s"%[xz])
		if witness.has("old_y") and not f.is_empty() and not baseline.is_empty() and witness.expected!="Mouth":
			var err:=absf(f.position.y-baseline.position.y)
			check(err<.000002,"unchanged terrain Y %s"%[xz])
			report.retained_original_y_max_mm=maxf(report.retained_original_y_max_mm,1000.*err)
			if f.position==baseline.position and f.normal==baseline.normal: report.retained_original_exact+=1
		report.floor_prospective+=1
	for check_data: Dictionary in p.wall_witnesses:
		var a:=vec(check_data.a)
		var b:=vec(check_data.b)
		for opposite: bool in [false,true]:
			var begin:= b if opposite else a
			var end:= a if opposite else b
			var hit := ray(begin,end,8)
			check(not hit.is_empty(),"closed side ray %s %s"%[a,opposite])
			report.wall_rays+=1
			check(sweep(begin,end),"closed side capsule %s %s"%[a,opposite])
			report.wall_capsule_sweeps+=1
	for route: Dictionary in p.rider_axes:
		var start:=vec(route.a)
		var finish:=vec(route.b)
		check(not sweep(start,finish,.30,1.80) and not sweep(finish,start,.30,1.80),
			"no transverse riser contact on interior rider axis")
		report.rider_axis_clear+=2
	print("W402_WIDE_COMPACT ",JSON.stringify(report))
	quit(int(not report.failures.is_empty()))
