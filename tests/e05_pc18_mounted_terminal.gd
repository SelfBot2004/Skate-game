extends "res://tests/e05_west_guarded_reach_gate.gd"
## Experimental held diagnostic: original host, replace the upper fade only.
## Cap, route, and terrain updates are never persisted.
func rec(hit:Dictionary)->Array:
	if hit.is_empty(): return []
	return [hit.collider.get_instance_id(),hit.position,hit.normal]
func capture(points:PackedVector3Array)->Array:
	var hits: Array=[]
	for p in points:
		hits.append(rec(ray(p+Vector3.UP*.07,p-Vector3.UP*.08)))
	return hits
func qprobe(p: Vector3)->Dictionary:
	return ray(p+Vector3.UP*.03,p-Vector3.UP*.03)
func sweep(from:Vector3,to:Vector3, excluded:Array[RID]=[])->PackedFloat32Array:
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.22
	capsule.height=1.49
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=capsule
	q.transform=Transform3D(Basis.IDENTITY,from+Vector3.UP*.36)
	q.motion=to-from
	q.collision_mask=1
	q.exclude=excluded
	return root.world_3d.direct_space_state.cast_motion(q)
func run()->void:
	print("E05_MOUNTED_BEGIN")
	var inst:Node3D=load(FIXTURE).instantiate()
	root.add_child(inst)
	for i in 24: await physics_frame
	print("E05_MOUNTED_READY")
	var t:=inst.get_node("R74Terrain")
	var gates:=inst.get_node("E05WestHolds")
	check(t.e05_west_installed and t.e05_west_spans==[SPAN],"actual old reach")
	check(gates.closed_ready and gates.installed.size()==2,"actual original two caps")
	if not errors.is_empty():
		finish({})
		return
	var upper:=PackedVector3Array()
	var lower:=PackedVector3Array()
	var suffix_probes:=PackedVector3Array()
	var prior_probes:=PackedVector3Array()
	var archived := 0
	var orig:=PackedVector3Array()
	var exact_pins:Dictionary={}
	var delta_to_terminal := 0.
	for region: String in t.P75_REGIONS:
		var part:Dictionary=t._e05_west_parts[0][region]
		var cs:PackedVector2Array=part.coords
		var vs:PackedVector3Array=part.faces
		if region=="TieInCaps": orig=vs
		for i in range(0,cs.size(),3):
			var maxs := maxf(cs[i].x,maxf(cs[i+1].x,cs[i+2].x))
			var mins := minf(cs[i].x,minf(cs[i+1].x,cs[i+2].x))
			if maxs<=31.:
				archived+=1
				prior_probes.append((vs[i]+vs[i+1]+vs[i+2])/3.)
				if region=="TieInCaps": lower.append_array(vs.slice(i,i+3))
			else:
				check(region=="TieInCaps" and mins>=31.,"upper fade triangles partition exactly at seam")
				var triangle:=PackedVector3Array()
				for j in range(i,i+3):
					var param:=cs[j]
					var old:=vs[j]
					var v:Vector3=old if param.x==31. else t._e05_west_xyz(param.x,param.y,Vector2(10.,48.505))
					check(Vector2(v.x,v.z)==Vector2(old.x,old.z),"exact unchanged projected fan")
					if param.x==31.: exact_pins[param.y]=v
					if param.x==32.25: delta_to_terminal=maxf(delta_to_terminal,absf(v.y-old.y))
					triangle.append(v)
				upper.append_array(triangle)
				suffix_probes.append((triangle[0]+triangle[1]+triangle[2])/3.)
	check(archived==2128 and exact_pins.size()==15 and upper.size()/3==308,"published native face counts")
	var owner:=t.get_node("E05WestTieInCaps/Collision") as StaticBody3D
	var old_shape:=owner.get_child(0) as CollisionShape3D
	var existing:=old_shape.shape as ConcavePolygonShape3D
	check(existing.get_faces()==orig,"generator actual collider exact")
	var baseline:=capture(prior_probes)
	var caps_before:Dictionary={}
	var cap_rays:=0
	for cap:Dictionary in gates.installed.values():
		var samples:Array=[]
		var front:=Vector3(-cap.axis.y,0.,cap.axis.x)
		for u:float in [-.44,-.27,0.,.27,.44]:
			var xy:Vector2=cap.xz+cap.axis*float(cap.width)*u
			var mid:=Vector3(xy.x,cap.bottom+.64,xy.y)
			for side:float in [-1.,1.]:
				var d:=front*.75*side
				var h:=ray(mid+d,mid-d)
				check(not h.is_empty() and h.collider==cap.body,"baseline exact cap hit")
				var travel:=sweep(mid+d,mid-d)
				check(travel.size()==2 and travel[0]>0. and travel[1]<1.,"baseline swept closure")
				samples.append([mid+d,mid-d,rec(h),travel,sweep(mid+d,mid-d,[cap.body.get_rid()]),sweep(mid+d,mid-d,[owner.get_rid()]),u,side])
		caps_before[cap.id]=samples
	if not errors.is_empty():
		finish({})
		return
	var prefix:=ConcavePolygonShape3D.new()
	prefix.set_faces(lower)
	prefix.backface_collision=existing.backface_collision
	old_shape.shape=prefix
	var replacement:=CollisionShape3D.new()
	var added:=ConcavePolygonShape3D.new()
	added.set_faces(upper)
	added.backface_collision=existing.backface_collision
	replacement.shape=added
	owner.add_child(replacement)
	await physics_frame
	await physics_frame
	var after:=capture(prior_probes)
	var exact_prior := 0
	var misses := 0
	for i in baseline.size():
		if baseline[i].is_empty(): continue
		if after[i]==baseline[i]: exact_prior+=1
		else: misses+=1
	var supported:=0
	var max_rise:=0.
	var duplicates:=0
	for p in suffix_probes:
		var h:=qprobe(p)
		if h.is_empty(): continue
		if h.collider==owner and h.shape==1:
			supported+=1
			max_rise=maxf(max_rise,absf(h.position.y-p.y))
			if not ray(p+Vector3.UP*.02,p-Vector3.UP*.02,h.rid).is_empty(): duplicates+=1
	for cap:Dictionary in gates.installed.values():
		for sample:Array in caps_before[cap.id]:
			check(rec(ray(sample[0],sample[1]))==sample[2],"exact same cap hit")
			var new_travel:=sweep(sample[0],sample[1])
			if new_travel!=sample[3]:
				print("E05_CAP_WITNESS "+JSON.stringify({"cap":cap.id,"u":sample[6],"side":sample[7],"before":Array(sample[3]),"after":Array(new_travel),"before_without_cap":Array(sample[4]),"after_without_cap":Array(sweep(sample[0],sample[1],[cap.body.get_rid()])),"before_without_tie":Array(sample[5]),"after_without_tie":Array(sweep(sample[0],sample[1],[owner.get_rid()]))}))
			check(new_travel==sample[3],"exact same cap sweep")
			cap_rays+=1
	check(gates.closed_ready and gates.installed.size()==2,"old caps still physically installed")
	check(misses==0,"upstream hit mismatch")
	check(supported==308 and duplicates==0 and max_rise<.0003,"new sole support in old fade region")
	# Quantitative intentional reject: hard candidate cannot end here against original land.
	check(delta_to_terminal<.003,"bounded forward hard section fails original macro landing")
	print("E05_TERMINAL_MOUNTED_DIAGNOSTIC "+JSON.stringify({"checks":checks,"errors":errors,"prefix_triangle_count":archived,"unchanged_seam_vertices":exact_pins.size(),"retained_original_upstream_rays":exact_prior,"baseline_upstream_ray_misses":baseline.count([]),"changed_original_upstream_rays":misses,"original_cap_rays":cap_rays,"original_cap_sweeps":cap_rays,"candidate_rays_supported":supported,"alternate_nearby_support_rays":duplicates,"max_candidate_height_error_mm":max_rise*1000.,"outgoing_hard_vs_old_macro_height_gap_mm":delta_to_terminal*1000.,"scope":"temporary actual host diagnostic; no persisted changes or geometry credit"}))
	quit(int(not errors.is_empty()))
