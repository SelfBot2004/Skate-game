extends SceneTree
var owner: StaticBody3D
var col: CollisionShape3D
func _initialize() -> void:
	call_deferred("run")
func v(r: Array) -> Vector3:
	return Vector3(r[0],r[1],r[2])
func shape(rows: Array) -> ConcavePolygonShape3D:
	var f := PackedVector3Array()
	for q: Array in rows:
		var a := v(q[0])
		var b := v(q[1])
		var c := v(q[2])
		f.append_array(PackedVector3Array([a,b,c] if (c-a).cross(b-a).y>0. else [a,c,b]))
	var n := ConcavePolygonShape3D.new()
	n.backface_collision=true
	n.set_faces(f)
	return n
func ray(at: Vector3, exclude: Array[RID]=[]) -> Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP,at-Vector3.UP,1,exclude))
func sig(at: Vector3) -> Array:
	var h := ray(at)
	return [] if h.is_empty() else [h.collider==owner,h.position.y,h.normal]
func run() -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("E05_REBASE_JSON")))
	if not d is Dictionary or d.before.size()!=2 or d.parent_local.size()!=2 or d.outside.size()!=2 or d.collar.size()!=72:
		quit(2)
		return
	owner=StaticBody3D.new()
	col=CollisionShape3D.new()
	owner.add_child(col)
	col.shape=shape(d.before)
	root.add_child(owner)
	var anchor := v(d.anchor)
	for i in 3: await physics_frame
	var pts: Array[Vector3]=[]
	var baseline: Array=[]
	for face: Array in d.outside:
		for a: float in [.09,.19,.29,.39,.49,.59]:
			for b: float in [.09,.19,.29]:
				var p := anchor+v(face[0])*a+v(face[1])*b+v(face[2])*(1.-a-b)
				pts.append(p)
				baseline.append(sig(p))
	# Same two original triangles: distinguish transform arithmetic from cutting.
	col.shape=shape(d.parent_local)
	owner.position=anchor
	for i in 3: await physics_frame
	var parent_exact:=0
	var parent_max_y:=0.
	var parent_max_n:=0.
	var parent_misses:=0
	for i in pts.size():
		var control:=sig(pts[i])
		if control.size()==3 and baseline[i].size()==3 and control[0] and baseline[i][0]:
			if control==baseline[i]: parent_exact+=1
			parent_max_y=maxf(parent_max_y,absf(control[1]-baseline[i][1]))
			parent_max_n=maxf(parent_max_n,control[2].distance_to(baseline[i][2]))
		else: parent_misses+=1
	col.shape=shape(d.outside+d.collar)
	for i in 3: await physics_frame
	var exact:=0
	var max_y:=0.
	var max_n:=0.
	var misses:=0
	for i in pts.size():
		var out:=sig(pts[i])
		if out.size()==3 and baseline[i].size()==3 and out[0] and baseline[i][0]:
			if out==baseline[i]: exact+=1
			max_y=maxf(max_y,absf(out[1]-baseline[i][1]))
			max_n=maxf(max_n,out[2].distance_to(baseline[i][2]))
		else: misses+=1
	var collar_hits:=0
	var collar_peak:=0.
	var duplicates:=0
	for face: Array in d.collar:
		var pp:=anchor+(v(face[0])+v(face[1])+v(face[2]))/3.
		var h:=ray(pp)
		if not h.is_empty() and h.collider==owner:
			collar_hits+=1
			collar_peak=maxf(collar_peak,absf(h.position.y-pp.y))
		duplicates+=int(not ray(pp,[owner.get_rid()]).is_empty())
	var seam_peak:=0.
	var seam_hits:=0
	for j in 2:
		for k in range(1,16):
			var pp:=anchor+v(d.outer[j]).lerp(v(d.outer[j+1]),k/16.)
			var h:=ray(pp)
			if not h.is_empty() and h.collider==owner:
				seam_hits+=1
				seam_peak=maxf(seam_peak,absf(h.position.y-pp.y))
	var ok:=exact==pts.size() and collar_hits==72 and duplicates==0 and seam_hits==30 and maxf(collar_peak,seam_peak)<.0001
	print("E05_REBASE_NATIVE ",JSON.stringify({"parent_rebase_exact":parent_exact,"parent_rebase_missing":parent_misses,"parent_rebase_max_y_mm":parent_max_y*1000.,"parent_rebase_max_normal_delta":parent_max_n,"before_after_exact":exact,"before_after_total":pts.size(),"exterior_missing":misses,"max_exterior_height_mm":max_y*1000.,"max_exterior_normal_delta":max_n,"supported_collar_faces":collar_hits,"collar_duplicate_hits":duplicates,"supported_toe_seam_points":seam_hits,"max_collar_height_mm":collar_peak*1000.,"max_toe_seam_height_mm":seam_peak*1000.,"pass":ok}))
	quit(int(not ok))
