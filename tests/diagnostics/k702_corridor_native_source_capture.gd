extends SceneTree
## Read-only complement to the basin capture, in the original 80-road-hold host.
const HOST := "res://examples/breakwater_r74/survey_capped_walk/K702InteriorJoinClosedQA.tscn"
const HARD := -248.75
const Z := 342.
const REGION := Rect2(-253.,338.5,7.,7.)

func _initialize() -> void: run.call_deferred()
func xyz(v: Vector3) -> Array: return [v.x,v.y,v.z]

func shape_dump(cs: CollisionShape3D) -> Dictionary:
	var shape := cs.shape as ConcavePolygonShape3D
	var points := shape.get_faces()
	var selected: Array = []
	for i in range(0,points.size(),3):
		var a := cs.global_transform*points[i]
		var b := cs.global_transform*points[i+1]
		var c := cs.global_transform*points[i+2]
		var mn := Vector2(minf(a.x,minf(b.x,c.x)),minf(a.z,minf(b.z,c.z)))
		var mx := Vector2(maxf(a.x,maxf(b.x,c.x)),maxf(a.z,maxf(b.z,c.z)))
		if REGION.intersects(Rect2(mn,mx-mn),true):
			selected.append([i/3,xyz(a),xyz(b),xyz(c)])
	return {"full_triangles":points.size()/3,"faces_world_xyz":selected,"backfaces":shape.backface_collision}

func run() -> void:
	var target := OS.get_environment("K702_CORRIDOR_SOURCE_OUT")
	if not target.begins_with("/tmp/") or FileAccess.file_exists(target):
		printerr("K702_CORRIDOR_SOURCE_OUT must be a new file under /tmp/")
		quit(2)
		return
	var scene := (load(HOST) as PackedScene).instantiate()
	root.add_child(scene)
	for i in 38: await physics_frame
	var left := scene.get_node("K702SurveyClosedQALeaf2") as Node3D
	var right := scene.get_node("K702SurveyClosedQALeaf3") as Node3D
	var gap := scene.get_node("K702PanelProtectedGap") as Node3D
	var roads := scene.get_node("RoadBatchHolds")
	var t := scene.get_node("R74Terrain")
	if not (left.installed and right.installed and gap.installed and gap.exact_pins==18
			and left.caps.size()==2 and right.caps.size()==2 and roads.closed_ready and roads.installed.size()==80):
		printerr("Original 80-road-hold joined corridor did not mount as expected")
		quit(3)
		return
	var local := shape_dump(left.pavement_body.get_child(0) as CollisionShape3D)
	var section: Array = []
	var packed_wall := 0
	for tri: Array in local.faces_world_xyz:
		var n := 0
		for p: Array in tri.slice(1):
			if p[0]!=HARD: continue
			n+=1
			if p not in section: section.append(p)
		if n==3: packed_wall+=1
	section.sort_custom(func(a: Array,b: Array): return a[1]<b[1] if a[2]==b[2] else a[2]<b[2])
	if section.size()!=16 or packed_wall!=12:
		printerr("Original corridor terminal ring/endwalls differ")
		quit(4)
		return
	var caps: Array = []
	var probes: Array = []
	var space := root.world_3d.direct_space_state
	for cap: StaticBody3D in left.caps+right.caps:
		var cs := cap.get_child(0) as CollisionShape3D
		var box := cs.shape as BoxShape3D
		var ts := cs.global_transform
		caps.append({"name":String(cap.name),"parent":String(cap.get_parent().name),"position":xyz(ts.origin),
			"basis":[xyz(ts.basis.x),xyz(ts.basis.y),xyz(ts.basis.z)],"box_size":xyz(box.size),
			"layer":cap.collision_layer,"mask":cap.collision_mask,"disabled":cs.disabled})
		for u: float in [-1.5,0.,1.5]:
			for side: float in [-1.,1.]:
				var p := ts.origin+ts.basis.z*u+Vector3.UP*.08
				var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(
					p+ts.basis.x*.20*side,p-ts.basis.x*.20*side,1))
				if h.get("collider")!=cap:
					printerr("An original corridor panel did not stop the named witness: "+str(cap.get_path()))
					quit(5)
					return
				probes.append([String(cap.name),u,side,xyz(h.position)])
	var floor_hits: Dictionary = {}
	for x: float in [-252.37,-252.32,-251.90,-251.40,-250.40,-249.60,-248.80,-248.752,-248.748,-248.60,-247.70]:
		for u: float in [-2.,-1.87,-1.74,-.875,0.,.875,1.74,1.87,2.]:
			var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(
				Vector3(x,2.1,Z+u),Vector3(x,-.65,Z+u),1))
			var key: String="MISS" if h.is_empty() else str(h.collider.name)
			floor_hits[key]=int(floor_hits.get(key,0))+1
	var ids: Array = roads.installed.keys()
	ids.sort()
	var full := {"host":HOST,"scope":"original corridor only; no gameplay/terrain/cap edits",
		"fixed_fps":60,"local_owner":local,"hard_x_m":HARD,
		"literal_pavement_end_vertices_xyz":section,"existing_endwall_triangles":packed_wall,
		"four_original_panel_boxes":caps,"24_named_panel_hits":probes,"80_original_road_holds":ids,
		"floor_first_hit_counts":floor_hits,
		"local_macro":shape_dump(t.get_node("MacroFormationCollision").get_child(0) as CollisionShape3D)}
	var file := FileAccess.open(target,FileAccess.WRITE)
	if file==null:
		quit(6)
		return
	file.store_string(JSON.stringify(full))
	file.close()
	print("K702_CORRIDOR_CAPTURE_OK "+target)
	quit()
