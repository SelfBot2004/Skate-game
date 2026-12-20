extends "res://tests/n04_s81_void_compact.gd"
## Compare a single conceptual old macro owner in separate held query masks.

func in_band(xz: Vector2, ring: Array) -> bool:
	var s: Array[float] = []
	for i: int in range(3):
		var va: Array=ring[i]
		var vb: Array=ring[(i+1)%3]
		var a:=Vector2(va[0],va[2])
		var b:=Vector2(vb[0],vb[2])
		s.append((b-a).cross(xz-a))
	return (s[0]>=0. and s[1]>=0. and s[2]>=0.) or (s[0]<=0. and s[1]<=0. and s[2]<=0.)

func run() -> void:
	var originals:=read_document("n04-va-y04-s81-lower-catchment-native.json")
	var design:=read_document("n04-va-y04-s81-lower-split-plan.json")
	var faces: Array = originals.native_triangles.MacroFormationCollision
	var old_pos: int=design.old_source_face
	assert(faces[old_pos]==design.old_triangle)
	var revised:=faces.duplicate()
	revised.remove_at(old_pos)
	revised.insert(old_pos,design.new_triangles[1])
	revised.insert(old_pos,design.new_triangles[0])
	var old:=mount_faces("OldCapturedMacro",faces,1)
	var new:=mount_faces("SameOwnerCandidate",revised,2)
	for _i: int in range(4):
		await physics_frame
	var native_gap_misses:=0
	var covered:=0
	var worst_gap_y:=0.
	for each: Dictionary in design.witnesses:
		var p:=Vector2(each.xz[0],each.xz[1])
		var o:=has_hit(p,1)
		if o.is_empty(): native_gap_misses+=1
		var h:=has_hit(p,2)
		if h.get("collider")==new:
			covered+=1
			worst_gap_y=maxf(worst_gap_y,absf(h.position.y-each.expected_y))
	var support_pairs:=0
	var exact_support:=0
	var emax:=0.
	var nmax:=0.
	var missing_support:=0
	var unexpected_support:=0
	var comparisons:=0
	var band: Array=[design.old_triangle[1],design.new_triangles[0][1],design.old_triangle[0]]
	for ix: int in range(46):
		for iz: int in range(36):
			var p:=Vector2(-84.99+.1*ix,219.98+.02*iz)
			if in_band(p,band):continue
			comparisons+=1
			var o:=has_hit(p,1)
			var n:=has_hit(p,2)
			if o.get("collider")!=old:
				if n.get("collider")==new: unexpected_support+=1
				continue
			if n.get("collider")!=new:
				missing_support+=1
				continue
			support_pairs+=1
			emax=maxf(emax,absf(o.position.y-n.position.y))
			nmax=maxf(nmax,(o.normal-n.normal).length())
			if o.position==n.position and o.normal==n.normal: exact_support+=1
	print("N04_S81_SAME_OWNER_SPLIT_COMPACT "+JSON.stringify({"scope":"COMPACT_SEPARATE_MACRO_MASKS_NOT_HOST",
		"original_triangles":faces.size(),"candidate_triangles":revised.size(),
		"gap_witnesses":design.witnesses.size(),"old_gap_miss_count":native_gap_misses,
		"candidate_gap_support_count":covered,"candidate_gap_height_error_m":worst_gap_y,
		"nonband_comparisons":comparisons,"support_pairs":support_pairs,
		"exact_support_pairs":exact_support,"max_y_difference_m":emax,"max_normal_difference":nmax,
		"missing_old_floor":missing_support,"unexpected_exterior_floor":unexpected_support,
		"all_exact":exact_support==support_pairs and missing_support==0 and unexpected_support==0}))
	quit(0 if exact_support==support_pairs and missing_support==0 and unexpected_support==0 else 1)
