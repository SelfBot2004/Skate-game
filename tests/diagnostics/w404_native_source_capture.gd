extends SceneTree
## Read-only capture of complete original W404 shapes plus local macro triangles.
const HOST := "res://examples/breakwater_r74/west_walk/WestFootwayQA.tscn"
const OWNERS := ["W404EastArmFootway", "W404WestArmFootway"]
const BOX := Rect2(-447.,84.,16.,20.)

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

func run() -> void:
	var target := OS.get_environment("W404_SOURCE_OUT")
	if not target.begins_with("/tmp/") or FileAccess.file_exists(target):
		printerr("W404_SOURCE_OUT must be a new file under /tmp/")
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
	if not (t.get("generated")==true and t.walk_rejected.is_empty() and t.walk_rows.size()==4
			and h.closed_ready and h.installed.size()==8 and roads.closed_ready and roads.installed.size()==86):
		printerr("Original mounted W404 host/guard counts did not match")
		quit(3)
		return
	var out: Dictionary = {"host":HOST,"scope":"unmodified opt-in host; capture only",
		"macro_box_xz":[xz(BOX.position),xz(BOX.end)],"parts":{},"cuts":{},"cap_rows":{},
		"old_cap_ids":[],"overlapping_old_native_road_cuts":[]}
	for nam: String in OWNERS:
		var r: Dictionary = t.walk_rows[nam]
		var cut: Array = []
		for item: Dictionary in r.cuts:
			cut.append(verts(item.verts))
		out.cuts[nam]=cut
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
	print("W404_CAPTURE_OK "+target)
	quit()
