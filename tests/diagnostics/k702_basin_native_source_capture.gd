extends SceneTree
## Read-only K702 basin native collision ownership capture. No joins or guard changes.
const HOST := "res://examples/breakwater_r74/k702_promenade/K702PromenadeQA.tscn"
const OWNERS := ["K702BasinPromenade"]
const BOX := Rect2(-255.,337.,9.,10.)

func _initialize() -> void:
	run.call_deferred()

func xyz(v: Vector3) -> Array:
	return [v.x,v.y,v.z]

func xz(v: Vector2) -> Array:
	return [v.x,v.y]

func verts(points: Variant) -> Array:
	var out: Array = []
	for v: Vector3 in points:
		out.append(xyz(v))
	return out

func shape_dump(cs: CollisionShape3D, use_box: bool) -> Dictionary:
	var shape := cs.shape as ConcavePolygonShape3D
	assert(shape != null)
	var source := shape.get_faces()
	var faces: Array = []
	for i in range(0,source.size(),3):
		var a := cs.global_transform * source[i]
		var b := cs.global_transform * source[i+1]
		var c := cs.global_transform * source[i+2]
		var mn := Vector2(minf(a.x,minf(b.x,c.x)),minf(a.z,minf(b.z,c.z)))
		var mx := Vector2(maxf(a.x,maxf(b.x,c.x)),maxf(a.z,maxf(b.z,c.z)))
		if use_box and not BOX.intersects(Rect2(mn,mx-mn),true):
			continue
		faces.append([i/3,xyz(a),xyz(b),xyz(c)])
	return {"face_count":source.size()/3,"backface_collision":shape.backface_collision,
		"collision_layer":cs.get_parent().collision_layer,"faces_world_xyz":faces}

func box_dump(body: StaticBody3D) -> Array:
	var boxes: Array = []
	for v in body.find_children("*","CollisionShape3D",true,false):
		var c := v as CollisionShape3D
		var shape := c.shape as BoxShape3D
		if shape==null: continue
		var m := c.global_transform
		boxes.append({"node_path":str(body.get_path_to(c)),"disabled":c.disabled,"size_xyz":xyz(shape.size),
			"origin_xyz":xyz(m.origin),"basis_xyz":[xyz(m.basis.x),xyz(m.basis.y),xyz(m.basis.z)]})
	return boxes

func native_hit(q: Vector2) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(Vector3(q.x,3.,q.y),Vector3(q.x,-1.,q.y),1)
	query.hit_back_faces=false
	var hit := root.world_3d.direct_space_state.intersect_ray(query)
	if hit.is_empty(): return {}
	return {"owner":str(hit.collider.get_path()),"xyz":xyz(hit.position),
		"normal_xyz":xyz(hit.normal),"face":hit.face_index}

func run() -> void:
	var target := OS.get_environment("K702_BASIN_SOURCE_OUT")
	if not target.begins_with("/tmp/") or FileAccess.file_exists(target):
		printerr("K702_BASIN_SOURCE_OUT must be a new file under /tmp/")
		quit(2)
		return
	var entry:=load(HOST) as PackedScene
	var scene:=entry.instantiate()
	root.add_child(scene)
	for i in 36:
		await physics_frame
	var t:=scene.get_node("R74Terrain")
	var h:=scene.get_node("WestFootwayHolds")
	var roads:=scene.get_node("RoadBatchHolds")
	if not (t.get("generated")==true and t.walk_rejected.is_empty() and t.walk_rows.size()==5
			and h.closed_ready and h.installed.size()==10 and roads.closed_ready and roads.installed.size()==86 and t.road_rows.size()==43
			and is_equal_approx(float(t.stats.get("batch_length_m",0)),645.)):
		printerr("Original mounted K702 basin host/guard counts did not match")
		quit(3)
		return
	var out: Dictionary = {"host":HOST,"scope":"unmodified opt-in host; capture only",
		"macro_box_xz":[xz(BOX.position),xz(BOX.end)],"parts":{},"cuts":{},"cap_rows":{},
		"old_cap_ids":[],"overlapping_old_native_road_cuts":[],"all_cap_boxes":{},"native_floor_witnesses":[]}
	for nam: String in OWNERS:
		var r: Dictionary = t.walk_rows[nam]
		var cut: Array = []
		for item: Dictionary in r.cuts:
			cut.append(verts(item.verts))
		out.cuts[nam]=cut
		if cut.size()!=289 or float(r.end)!=224.:
			printerr("K702 basin cut chain differs")
			quit(5)
			return
		out.fade_ordinals=[285,286,287,288]
		for part: String in r.pieces:
			var cs:=t.get_node(nam+part+"/Collision").get_child(0) as CollisionShape3D
			out.parts[nam+part]=shape_dump(cs,false)
		for end: String in ["StartHold","EndHold"]:
			var id:=nam+end
			var spec: Dictionary=h.installed[id]
			var footprint: Array=[]
			for p: Vector2 in spec.footprint:
				footprint.append(xz(p))
			out.cap_rows[id]={"footprint_xz":footprint,"position_xz":xz(spec.xz),
				"axis_xz":xz(spec.axis),"station":spec.station,"bottom":spec.bottom,"width":spec.width}
	var macro := t.get_node("MacroFormationCollision").get_child(0) as CollisionShape3D
	out.macro=shape_dump(macro,true)
	var ids: Array = h.installed.keys() + roads.installed.keys()
	ids.sort()
	out.old_cap_ids=ids
	for book:Node in [h,roads]:
		for id:String in book.installed:
			var body:=book.get_node(id) as StaticBody3D
			var boxes:=box_dump(body)
			if boxes.is_empty() or body.collision_layer!=1:
				printerr("Missing physical box/layer: "+id)
				quit(6)
				return
			out.all_cap_boxes[id]={"collision_layer":body.collision_layer,"collision_mask":body.collision_mask,"boxes":boxes}
	for x:float in [-253.11,-252.40,-252.34,-252.24,-252.04,-251.79,-251.54,-251.29,-250.75,-249.75,-248.77,-248.73]:
		for z:float in [339.95,340.03,340.13,340.27,341.125,342.04,342.875,343.73,343.87,343.97,344.05]:
			var q:=Vector2(x,z)
			out.native_floor_witnesses.append({"probe_xz":xz(q),"hit":native_hit(q)})
	var seen: Dictionary = {}
	for group: Array in t._batch_bins.values():
		for cut: Dictionary in group:
			if not BOX.intersects(cut.bounds,true):
				continue
			var row:=verts(cut.verts)
			var key:=JSON.stringify(row)
			if seen.has(key):
				continue
			seen[key]=true
			out.overlapping_old_native_road_cuts.append(row)
	var file:=FileAccess.open(target,FileAccess.WRITE)
	if file==null:
		quit(4)
		return
	file.store_string(JSON.stringify(out))
	file.close()
	print("K702_BASIN_CAPTURE_OK "+target)
	quit()
