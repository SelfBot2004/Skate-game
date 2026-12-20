extends SceneTree
## Reduced native acceptance: same +2m compact owner, retaining original cap.
## Does not mount the macro or claim footage.
const SOURCE := preload("res://examples/breakwater_r74/n03_compact_batch/terrain.gd")
const TRIAL := "res://examples/breakwater_r74/j08_one_owner/mounted.gd"
const TRIAL_SPAN := Vector2(386.75,398.25)
const HOLD := preload("res://examples/breakwater_r74/road_batch/road_batch_holds.gd")
const ROAD_ID := "N03CompactN12Approach"
const SPAN := Vector2(386.75,394.25)
const S := 394.25
const CAP_END := 395.50
var errors: Array[String] = []
var count := 0

func _initialize() -> void:
	run.call_deferred()

func require(ok: bool, msg: String) -> void:
	count += 1
	if not ok: errors.append(msg)

func query(a: Vector3, b: Vector3, excluded: Array[RID]=[]) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(a,b,1,excluded)
	return root.world_3d.direct_space_state.intersect_ray(ray)

func native_body(id: String, faces: PackedVector3Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = id
	body.collision_mask = 0
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	root.add_child(body)
	return body

func finish(evidence: Dictionary) -> void:
	evidence["checks"] = count
	evidence["errors"] = errors
	print("J08_ONE_OWNER ",JSON.stringify(evidence))
	quit(int(not errors.is_empty()))

func run() -> void:
	var t: Node = load(TRIAL).new()
	var traffic: Dictionary = t.load_json(t.P75_TRAFFIC)
	var survey: Dictionary = t.load_json(t.TERRAIN)
	var override: Dictionary = t.load_json(t.OVERLAY)
	var source: Dictionary = t.load_json(t.N03_SPANS)
	var options: Array = source.spans.filter(func(r):return r.id==ROAD_ID)
	var rr: Array = traffic.roads.filter(func(r):return r.road=="N03")
	var profiles: Array = survey.road_profiles.filter(func(r):return r.id=="N03")
	var revisions: Array = override.terrain_profile_overrides.filter(func(r):return r.id=="N03")
	require(options.size()==1 and rr.size()==1 and profiles.size()==1 and revisions.size()<=1, "one committed compact row and N03 profile")
	if not errors.is_empty():
		t.free()
		finish({})
		return
	var row: Dictionary = options[0].duplicate(true)
	var route: Dictionary = rr[0]
	t.grid = survey.grid
	t._batch_load_guards(traffic)
	require(Vector2(row.start_m,row.end_m)==SPAN and row.section=="maintenance" and row.lateral_m==2. and route.width_m==7.3 and is_equal_approx(t.N02_CAP_M,1.25), "unchanged compact maintenance fixture")
	require(not route.sections.any(func(x):return x.type=="hold" and t._batch_overlap(Vector2(SPAN.x-1.25,CAP_END),Vector2(x.from_m,x.to_m))), "original compact formation not in a traffic hold")
	if not errors.is_empty():
		t.free()
		finish({})
		return
	# The stock _batch_load maintenance cross section before the compact override.
	row.profile = (profiles[0] if revisions.is_empty() else revisions[0]).stations_m_x_z_y
	row.width_m = route.width_m
	row.left_pave_m = float(route.width_m)*.5+t.N02_KERB_M+t.BATCH_SHOULDER
	row.right_pave_m = row.left_pave_m
	row.left_cut_m = float(route.width_m)*.5+t.BATCH_EDGE
	row.right_cut_m = row.left_cut_m

	var g:Dictionary=t._batch_build(row,TRIAL_SPAN)
	if g.is_empty():
		t.free()
		quit(2)
		return
	var out:Dictionary={}
	for part:String in g.parts:
		var data:Dictionary=g.parts[part]
		var triangles:Array=[]
		for i in range(0,data.faces.size(),3):
			if minf(data.coords[i].x,minf(data.coords[i+1].x,data.coords[i+2].x))<S:
				continue
			var heaviest:Array=[]
			for j in 3:
				var v:Vector3=data.faces[i+j]
				heaviest.append([v.x,v.y,v.z])
			triangles.append(heaviest)
		out[part]=triangles
	t.free()
	print("J08_FULL_ROAD_METRIC ",JSON.stringify(out,"",true,true))
	quit()
